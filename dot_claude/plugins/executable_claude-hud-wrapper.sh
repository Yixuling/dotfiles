#!/usr/bin/env bash
# claude-hud wrapper: runs the HUD, then post-processes its output.
#   - duration  "⏱️  15m"   -> "⏱ 15m"    (emoji stopwatch + FE0F -> bare U+23F1, same icon as Cache)
#   - Cache line gets "│ Full in 2h 13m" when the current rate exhausts a usage
#     window before it resets (same linear projection and 10% floor as the HUD's red pace)
# Lives outside plugins/cache/, so plugin upgrades do not overwrite it.

cols=${COLUMNS:-}
case "$cols" in ""|*[!0-9]*) cols=$(stty size 2>/dev/null </dev/tty | awk '{print $2}');; esac
case "$cols" in ""|*[!0-9]*) cols=120;; esac
export COLUMNS=$(( cols > 4 ? cols - 4 : 1 ))

# shellcheck disable=SC2012 # version directories only, names are plain digits and dots
plugin_dir=$(ls -d "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/plugins/cache/*/claude-hud/*/ 2>/dev/null \
  | awk -F/ '{ print $(NF-1) "\t" $(0) }' \
  | grep -E '^[0-9]+\.[0-9]+\.[0-9]+[[:space:]]' \
  | sort -t. -k1,1n -k2,2n -k3,3n -k4,4n | tail -1 | cut -f2-)

[ -n "$plugin_dir" ] || exit 0

BUN="$HOME/.local/share/mise/installs/bun/latest/bin/bun"
[ -x "$BUN" ] || BUN=$(command -v bun) || exit 0

# The HUD consumes stdin, so keep a copy for the full-ETA step.
input=$(cat)

# No perl means the icons stay mismatched and no ETA, which beats a blank statusline.
if command -v perl >/dev/null 2>&1; then
  relabel() { perl -CSAD -pe 's/\x{23F1}\x{FE0F}\x20*/\x{23F1} /g'; }
  eta() {
    HUD_STDIN="$input" perl -CSD -MJSON::PP -e '
      my $d = eval { decode_json($ENV{HUD_STDIN}) } || {};
      my $now = time;
      # Mirrors formatDuration in src/render/time.ts.
      sub dur {
        my $m = int(($_[0] + 59) / 60);
        return "${m}m" if $m < 60;
        my $h = int($m / 60); $m %= 60;
        if ($h >= 24) { my $days = int($h / 24); return $h % 24 ? "${days}d " . ($h % 24) . "h" : "${days}d" }
        return $m ? "${h}h ${m}m" : "${h}h";
      }
      my @parts;
      for ([five_hour => "Full", 5 * 3600], [seven_day => "Weekly full", 7 * 86400]) {
        my ($key, $label, $window) = @$_;
        my $w = ref $d->{rate_limits} eq "HASH" ? $d->{rate_limits}{$key} : undef;
        next unless ref $w eq "HASH";
        my ($pct, $reset) = ($w->{used_percentage}, $w->{resets_at});
        next unless defined $pct && defined $reset && $pct >= 10 && $pct < 100;
        my $remaining = $reset - $now;
        my $elapsed = $window - $remaining;
        next unless $remaining > 0 && $elapsed > 0;
        my $full_in = (100 - $pct) * $elapsed / $pct;
        next unless $full_in < $remaining;
        push @parts, "\e[2m$label\e[0m \e[31min " . dur($full_in) . "\e[0m";
      }
      my $extra = join "", map { " \x{2502} $_" } @parts;
      while (<STDIN>) {
        s/$/$extra/ if $extra && /\e\[2mCache\e\[0m/;
        print;
      }
    '
  }
else
  relabel() { cat; }
  eta() { cat; }
fi

printf '%s' "$input" | "$BUN" --env-file /dev/null "${plugin_dir}src/index.ts" | relabel | eta
