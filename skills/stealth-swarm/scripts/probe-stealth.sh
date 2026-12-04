#!/usr/bin/env bash
set -euo pipefail

# Discovers active free/stealth CHAT models across OpenCode, Vercel AI Gateway,
# and Cloudflare AI Gateway.
#
# Output: JSON array of ready targets
#   [{"provider":"...","model":"...","endpoint":"..."}]
#
# Only chat/completions-capable models are emitted. Image, video, audio,
# speech, embedding and reranking models are skipped because a subagent
# dispatched to them will fail.
# Set INCLUDE_NON_CHAT=1 to disable this filter.

POOL="[]"
INCLUDE_NON_CHAT="${INCLUDE_NON_CHAT:-0}"

# Model-id fragments that identify non-chat models. Delimiter-aware so that
# e.g. "wan-v2.5" matches but "qwen" does not.
NON_CHAT_RE='(^|[/_.-])(t2v|i2v|v2v|tts|stt|asr|whisper|transcri(be|ption)|speech|audio|voice|image|images|video|embed|embedding|rerank|reranking|moderation|guard|flux|diffusion|sdxl|wan|veo|sora|kling|seedance|nano-banana|dall-e|midjourney|stable-diffusion)([/_.-]|$)'

is_chat_model() {
  local model="$1"
  [[ "$INCLUDE_NON_CHAT" == "1" ]] && return 0
  ! grep -Eiq "$NON_CHAT_RE" <<<"$model"
}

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
    is_chat_model "$model" || continue
    append_target "opencode" "$model" "cli:opencode"
  done < <(opencode models 2>/dev/null | grep -E '^(opencode/|.*:free$|.*-alpha$|.*stealth.*)' | head -n 8 || true)
fi

# 2. Vercel AI Gateway
if [[ -n "${AI_GATEWAY_API_KEY:-}" ]]; then
  # Assign then fall back: a partial body from a failed curl must not poison the JSON.
  V_MODELS=$(curl -fsS --max-time 30 \
    -H "Authorization: Bearer $AI_GATEWAY_API_KEY" \
    "https://ai-gateway.vercel.sh/v1/models" 2>/dev/null) || V_MODELS='{"data":[]}'
  while IFS= read -r model; do
    [[ -z "$model" ]] && continue
    is_chat_model "$model" || continue
    append_target "vercel-ai-gateway" "$model" "https://ai-gateway.vercel.sh/v1"
  done < <(jq -r --argjson all "$([[ "$INCLUDE_NON_CHAT" == "1" ]] && echo true || echo false)" '
    .data[]?
    | select($all or .type == "language")
    | select(
        (((.pricing.input // .pricing.prompt // "0") | tostring | tonumber? // 0) == 0)
        or (.id | test("free|alpha|stealth"; "i"))
      )
    | .id' <<<"$V_MODELS" | head -n 8 || true)
fi

# 3. Cloudflare AI Gateway (Compat + Workers AI free tier)
if [[ -n "${CF_ACCOUNT_ID:-}" && -n "${CF_GATEWAY_ID:-}" && -n "${CF_AIG_TOKEN:-}" ]]; then
  CF_BASE="https://gateway.ai.cloudflare.com/v1/${CF_ACCOUNT_ID}/${CF_GATEWAY_ID}/compat"
  CF_MODELS=$(curl -fsS --max-time 30 \
    -H "cf-aig-authorization: Bearer $CF_AIG_TOKEN" \
    -H "Authorization: Bearer ${CF_API_TOKEN:-$CF_AIG_TOKEN}" \
    "$CF_BASE/models" 2>/dev/null) || CF_MODELS='{"data":[]}'
  while IFS= read -r model; do
    [[ -z "$model" ]] && continue
    is_chat_model "$model" || continue
    append_target "cloudflare-ai-gateway" "$model" "$CF_BASE"
  done < <(jq -r '.data[]? | select(.id | test("^@cf/|free|alpha|stealth"; "i")) | .id' <<<"$CF_MODELS" | head -n 8 || true)

  # Fallback default Workers AI free-tier models if /models listing is restricted
  if [[ $(jq '[.[] | select(.provider=="cloudflare-ai-gateway")] | length' <<<"$POOL") -eq 0 ]]; then
    append_target "cloudflare-ai-gateway" "@cf/qwen/qwen2.5-coder-32b-instruct" "$CF_BASE"
    append_target "cloudflare-ai-gateway" "@cf/deepseek-ai/deepseek-r1-distill-qwen-32b" "$CF_BASE"
  fi
fi

echo "$POOL" | jq 'unique_by([.provider, .model])'
