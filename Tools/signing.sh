# Release signing policy. Keep machine-specific values in .signing.env (ignored by Git).
signing_config="${ULTRACAPTURE_SIGNING_CONFIG:-$PWD/.signing.env}"
if [[ -f "$signing_config" ]]; then
  # shellcheck disable=SC1090
  source "$signing_config"
fi
bundle_id=${BUNDLE_ID:-local.ultracapture.mac}

requirement() {
  codesign -d -r- "$1" 2>&1 | sed -n 's/^designated => //p'
}

verify_release() {
  local target="$1" dr team
  if [[ -z "${SIGN_IDENTITY:-}" || -z "${EXPECTED_REQUIREMENT_SHA256:-}" || -z "${EXPECTED_TEAM_SHA256:-}" ]]; then
    echo '缺少签名配置。请复制 .signing.env.example 为 .signing.env，并按 README 填写本机证书与身份校验值。' >&2
    return 1
  fi
  codesign --verify --strict "$target" || return 1
  [[ "$(plutil -extract CFBundleIdentifier raw "$target/Contents/Info.plist")" == "$bundle_id" ]] || return 1
  # Hash the complete requirement and team to avoid committing certificate identity data.
  dr=$(requirement "$target" | shasum -a 256 | awk '{print $1}')
  team=$(codesign -dv "$target" 2>&1 | grep '^TeamIdentifier=' | shasum -a 256 | awk '{print $1}')
  if [[ "$dr" != "$EXPECTED_REQUIREMENT_SHA256" || "$team" != "$EXPECTED_TEAM_SHA256" ]]; then
    echo '拒绝发布：签名身份与本机配置的稳定身份不匹配。请核对开发证书、团队和 Bundle ID。' >&2
    return 1
  fi
}
