#!/usr/bin/env bash
set -euo pipefail

# Discovers active free/stealth models across OpenCode, Vercel AI Gateway, and Cloudflare AI Gateway.
# Outputs JSON array of ready targets: [{"provider":"...","model":"...","endpoint":"..."}]

POOL="[]"

append_target() {
  local provider="$1" model="$2" endpoint="$3"
  POOL=$(jq -c --arg p "$provider" --arg m "$model" --arg e "$endpoint" \
    '. + [{"provider": $p, "model": $m, "endpoint": $e}]' <<<"$POOL")
}

# 1. OpenCode CLI free/stealth models
if command -v opencode >/dev/null 2>&1; then
  # Filter opencode-hosted free/stealth models (exclude paid anthropic/openai direct keys unless routed free)
  while IFS= read -r model; do
    [[ -z "$model" ]] && continue
    append_target "opencode" "$model" "cli:opencode"
  done < <(opencode models 2>/dev/null | grep -E '^(opencode/|.*:free$|.*-alpha$|.*stealth.*)' | head -n 8 || true)
fi

# 2. Vercel AI Gateway
if [[ -n "${AI_GATEWAY_API_KEY:-}" ]]; then
  V_MODELS=$(curl -fsS --max-time 6 \
    -H "Authorization: Bearer $AI_GATEWAY_API_KEY" \
    "https://ai-gateway.vercel.sh/v1/models" 2>/dev/null || echo '{"data":[]}')
  while IFS= read -r model; do
    [[ -z "$model" ]] && continue
    append_target "vercel-ai-gateway" "$model" "https://ai-gateway.vercel.sh/v1"
  done < <(jq -r '.data[]? | select((.pricing.prompt == "0" or .pricing.prompt == 0) or (.id | test("free|alpha|stealth|preview"; "i"))) | .id' <<<"$V_MODELS" | head -n 8 || true)
fi

# 3. Cloudflare AI Gateway (Compat + Workers AI free tier)
if [[ -n "${CF_ACCOUNT_ID:-}" && -n "${CF_GATEWAY_ID:-}" && -n "${CF_AIG_TOKEN:-}" ]]; then
  CF_BASE="https://gateway.ai.cloudflare.com/v1/${CF_ACCOUNT_ID}/${CF_GATEWAY_ID}/compat"
  CF_MODELS=$(curl -fsS --max-time 6 \
    -H "cf-aig-authorization: Bearer $CF_AIG_TOKEN" \
    -H "Authorization: Bearer ${CF_API_TOKEN:-$CF_AIG_TOKEN}" \
    "$CF_BASE/models" 2>/dev/null || echo '{"data":[]}')
  while IFS= read -r model; do
    [[ -z "$model" ]] && continue
    append_target "cloudflare-ai-gateway" "$model" "$CF_BASE"
  done < <(jq -r '.data[]? | select(.id | test("^@cf/|free|alpha|stealth"; "i")) | .id' <<<"$CF_MODELS" | head -n 8 || true)

  # Fallback default Workers AI free-tier models if /models listing is restricted
  if [[ $(jq '[.[] | select(.provider=="cloudflare-ai-gateway")] | length' <<<"$POOL") -eq 0 ]]; then
    append_target "cloudflare-ai-gateway" "@cf/qwen/qwen2.5-coder-32b-instruct" "$CF_BASE"
    append_target "cloudflare-ai-gateway" "@cf/deepseek-ai/deepseek-r1-distill-qwen-32b" "$CF_BASE"
  fi
fi

echo "$POOL" | jq .
