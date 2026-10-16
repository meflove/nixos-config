{
  pkgs,
  apiKeyPath,
  ...
}: let
  inherit (pkgs) curl jq;
  inherit (pkgs.lib) escapeShellArg;
in
  pkgs.writeShellApplication {
    name = "omc-usage-opencode";
    runtimeInputs = [curl jq];
    text = ''
      readonly usage_url="https://opencode.ai/zen/go/v1/usage"
      readonly key_file=${escapeShellArg apiKeyPath}

      if [[ ! -r "$key_file" ]]; then
        echo "omc-usage-opencode: api key is not readable: $key_file" >&2
        exit 1
      fi

      api_key=$(<"$key_file")

      if ! payload=$(curl --silent --show-error --fail --max-time 2.5 \
        --header "Authorization: Bearer $api_key" "$usage_url"); then
        echo "omc-usage-opencode: $usage_url is unavailable" >&2
        exit 1
      fi

      jq --exit-status --null-input --compact-output \
        --argjson usage "$payload" '
          def bucket($id; $label; $window):
            {
              id: $id,
              label: $label,
              usage: {type: "percent", value: (($window.percent // 0) | floor)}
            }
            + (if $window.resetsAt then {resetsAt: $window.resetsAt} else {} end);

          {
            version: 1,
            generatedAt: (now | todate),
            buckets: [
              bucket("rolling"; "5h"; $usage.usage.rolling),
              bucket("weekly"; "1w"; $usage.usage.weekly),
              bucket("monthly"; "1m"; $usage.usage.monthly)
            ]
          }
        '
    '';
  }
