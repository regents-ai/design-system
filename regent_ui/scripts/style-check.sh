#!/usr/bin/env bash
# Regent style check: prints file:line for each break of a STYLE.md rule in a site's own
# CSS, JS and templates, and exits 1 when it finds any. Vendored and ignored files are
# skipped. Usage: style-check.sh [root], where root holds the site's assets/ and lib/
# (a site's platform/ directory, or design-system's regent_ui/); the default is "."
# Needs ripgrep, awk and perl. It exits 2, never 0, when it could not check: one of them
# is not installed, root lacks assets/ or lib/, or a file could not be read.
set -euo pipefail
trap 'echo "style check: cannot finish, see the error above" >&2; exit 2' ERR

missing=""
command -v rg >/dev/null || missing="$missing ripgrep"
command -v awk >/dev/null || missing="$missing awk"
command -v perl >/dev/null || missing="$missing perl"
if [ -n "$missing" ]; then
  echo "style check: cannot run, not installed:$missing" >&2
  exit 2
fi

cd "${1:-.}"

exclude=(--glob '!assets/vendor/**' --glob '!**/node_modules/**' --glob '!**/style-check.sh')
found=$(mktemp)
trap 'rm -f "$found"' EXIT

# Reads rg-style "path:line:text" lines and records them under the rule's name.
emit() {
  sed -E -e "s#^\./##" -e "s/^([^:]+:[0-9]+):[[:space:]]*/\1: $1: /" >>"$found"
}

# rg exits 1 when nothing matches, a clean result. Any other exit (2 for a missing
# folder or an unreadable file) stops the check.
rg_or_none() {
  rg "$@" || [ $? -eq 1 ]
}

search() {
  local dir=$1
  shift
  rg_or_none --no-heading --with-filename --line-number "${exclude[@]}" "$@" "$dir"
}

files() {
  local dir=$1
  shift
  rg_or_none --files "${exclude[@]}" "$@" "$dir"
}

# Every colour outside design_system_tokens.css comes from a canonical CSS token
# (zero hardcoded hex literals in component or product stylesheets). A colour never
# runs on into a letter, digit, - or _, so an id such as #feed-order is not one.
files assets -g '*.css' -g '!*design_system_tokens.css' | while IFS= read -r file; do
  perl -0777 -ne '
    my @lines = split /\n/, $_, -1;
    s{/\*.*?\*/}{ (my $c = $&) =~ s/[^\n]/ /g; $c }gse;
    my %seen;
    while (/#[0-9a-fA-F]{3,8}(?![\w-])/g) {
      my $line = 1 + (substr($_, 0, $-[0]) =~ tr/\n//);
      next if $seen{$line}++;
      my $orig = $lines[$line - 1] // "";
      next if $orig =~ /style-check:\s*allow color\s+—\s+\w/;
      (my $shown = $orig) =~ s/^\s+//;
      print "$ARGV:$line:$shown\n";
    }
  ' "$file"
done | emit color

# Shadows come from the shadow scale or a layer's token. An approved exception carries
# its marker on its own line.
search assets -g '*.css' 'box-shadow:' |
  rg_or_none -v 'box-shadow:\s*(none|var\(--(shadow-|rg-layer))' |
  rg_or_none -v 'style-check: allow shadow — \w' | emit flat

# No glass. An approved exception carries its marker on its own line.
search assets -g '*.css' 'backdrop-filter|filter:\s*blur' |
  rg_or_none -v 'style-check: allow glass — \w' | emit glass

# A weight above 400 comes only from --font-weight-medium or --font-weight-semibold.
search assets -g '*.css' 'font-weight:\s*(bold|[5-9]00)' | emit weight

# Corners come from the radius scale: a --radius-* token, a calc that starts from one,
# 50% or inherit. No written radius and no polygon clip.
search assets -g '*.css' -e '9999px' -e 'border-[a-z-]*radius:' |
  rg_or_none -v 'border-[a-z-]*radius:\s*(50%|inherit|var\(--radius-(xs|sm|md|lg|xl|full)\)|calc\(\s*var\(--radius-(xs|sm|md|lg|xl|full)\)[^;}]*\))\s*(;|\}|$)' |
  emit shape
search assets -g '*.{css,js,mjs,ts,tsx}' 'clip-path:\s*polygon\(|clipPath\s*=\s*["'\''`]polygon\(' | emit shape

# No stacking numbers of our own, except inside a rule (or a rule nested in one) that
# sets isolation: isolate on its artwork root.
files assets -g '*.css' | while IFS= read -r file; do
  awk '
    function scan(s) {
      if (s ~ /isolation:[ \t]*isolate/) iso[depth] = 1
      if (s ~ /z-index:[ \t]*-?[0-9]/) pending[depth] = pending[depth] FILENAME ":" FNR ":" text "\n"
    }
    function close_block() {
      if (!iso[depth]) pending[depth - 1] = pending[depth - 1] pending[depth]
      depth--
      if (depth == 0) { printf "%s", pending[0]; pending[0] = "" }
    }
    {
      text = $0
      line = $0
      gsub(/\/\*([^*]|\*+[^*\/])*\*+\//, "", line)
      seg = ""
      for (i = 1; i <= length(line); i++) {
        c = substr(line, i, 1)
        if (c == "{") { scan(seg); seg = ""; depth++; iso[depth] = 0; pending[depth] = "" }
        else if (c == "}") { scan(seg); seg = ""; close_block() }
        else seg = seg c
      }
      scan(seg)
    }
  ' "$file"
done | emit stacking

# Every gradient blends in oklch: its first argument, before the first comma at the
# gradient's own depth and however many lines it runs over, says `in oklch`. Words inside
# a nested function, such as color-mix(in oklch, …), and comments do not count. A break is
# reported once per line, at the line where the gradient opens.
files assets -g '*.css' | while IFS= read -r file; do
  perl -0777 -ne '
    my @lines = split /\n/, $_, -1;
    s{/\*.*?\*/}{ (my $c = $&) =~ s/[^\n]/ /g; $c }gse;
    my %seen;
    while (/[a-z-]*-gradient\(/gi) {
      my $start = $-[0];
      my ($at, $depth, $first) = (pos, 0, "");
      while ($at < length) {
        my $c = substr($_, $at++, 1);
        if ($c eq "(") { $depth++ }
        elsif ($c eq ")") { last if $depth == 0; $depth-- }
        elsif ($c eq "," && $depth == 0) { last }
        elsif ($depth == 0) { $first .= $c }
      }
      next if $first =~ /(?:^|\s)in\s+oklch(?:\s|$)/i;
      my $line = 1 + (substr($_, 0, $start) =~ tr/\n//);
      next if $seen{$line}++;
      (my $shown = $lines[$line - 1]) =~ s/^\s+//;
      print "$ARGV:$line:$shown\n";
    }
  ' "$file"
done | emit gradient

# Motion is transform and opacity. A test's expected values are not motion.
search assets -g '*.{js,mjs,ts,tsx}' -g '!*.test.*' '\b(left|top|width|height|margin[A-Za-z]*):\s*\[' | emit motion

# Hover effects stay inside @media (hover: hover) so taps on touch screens never stick.
files assets -g '*.css' | while IFS= read -r file; do
  perl -0777 -ne '
    my @lines = split /\n/, $_, -1;
    my $raw = $_;
    s{/\*.*?\*/}{ (my $c = $&) =~ s/[^\n]/ /g; $c }gse;
    my @hover_stack;
    my $hover_depth = 0;
    my $pos = 0;
    my $buf = "";
    my $buf_start = 0;
    while ($pos < length($_)) {
      my $c = substr($_, $pos, 1);
      if ($c eq "{") {
        my $prelude = $buf;
        my $is_hover_media = ($prelude =~ /\@media\b[^{]*hover\s*:\s*hover/i) ? 1 : 0;
        if (!$is_hover_media && $hover_depth == 0 && $prelude =~ /:hover\b/i) {
          my $idx = index(lc($prelude), ":hover");
          my $line = 1 + (substr($_, 0, $buf_start + $idx) =~ tr/\n//);
          my $orig = $lines[$line - 1] // "";
          unless ($orig =~ /style-check:\s*allow hover\s+—\s+\w/) {
            (my $shown = $orig) =~ s/^\s+//;
            print "$ARGV:$line:$shown\n";
          }
        }
        push @hover_stack, $is_hover_media;
        $hover_depth += $is_hover_media;
        $buf = "";
        $buf_start = $pos + 1;
      } elsif ($c eq "}") {
        my $popped = pop @hover_stack;
        $hover_depth -= $popped if defined $popped;
        $buf = "";
        $buf_start = $pos + 1;
      } elsif ($c eq ";") {
        $buf = "";
        $buf_start = $pos + 1;
      } else {
        $buf .= $c;
      }
      $pos++;
    }
  ' "$file"
done | emit hover

# Never transition `all` or layout/paint-heavy geometry properties (`height`, `width`,
# `padding`, `margin`, `top`, `left`, `right`, `bottom`, `inset`, `box-shadow`).
files assets -g '*.css' | while IFS= read -r file; do
  perl -0777 -ne '
    my @lines = split /\n/, $_, -1;
    s{/\*.*?\*/}{ (my $c = $&) =~ s/[^\n]/ /g; $c }gse;
    while (/\btransition(?:-property)?\s*:\s*([^;{}]+)/gi) {
      my $val = $1;
      my $start = $-[0];
      my $line = 1 + (substr($_, 0, $start) =~ tr/\n//);
      my $orig = $lines[$line - 1] // "";
      next if $orig =~ /style-check:\s*allow transition\s+—\s+\w/;
      if ($val =~ /(?:^|,)\s*(?:all|height|width|min-height|max-height|min-width|max-width|padding(?:-[a-z-]+)?|margin(?:-[a-z-]+)?|top|left|right|bottom|inset(?:-[a-z-]+)?|box-shadow)(?=[\s,;]|$)/i) {
        (my $shown = $orig) =~ s/^\s+//;
        print "$ARGV:$line:$shown\n";
      }
    }
  ' "$file"
done | emit transition

# No `ease-in` (starts sluggish) or `scale(0)` (nothing spawns from zero) in UI CSS/JS,
# and no bouncy `outBack` curves in shared/product UI scripts.
files assets -g '*.css' | while IFS= read -r file; do
  perl -0777 -ne '
    my @lines = split /\n/, $_, -1;
    s{/\*.*?\*/}{ (my $c = $&) =~ s/[^\n]/ /g; $c }gse;
    my %seen;
    while (/(\bease-in\b(?!-out)|var\(--ease-in\)|\bscale\(\s*0\s*\))/gi) {
      my $line = 1 + (substr($_, 0, $-[0]) =~ tr/\n//);
      next if $seen{$line}++;
      my $orig = $lines[$line - 1] // "";
      next if $orig =~ /style-check:\s*allow easing\s+—\s+\w/;
      (my $shown = $orig) =~ s/^\s+//;
      print "$ARGV:$line:$shown\n";
    }
  ' "$file"
done | emit easing

search assets -g '*.{js,mjs,ts,tsx}' -g '!*.test.*' -e 'outBack' -e '["'\'']ease-in["'\'']' |
  rg_or_none -v 'style-check: allow easing — \w' | emit easing

# Full-height shells use 100dvh or 100svh, never 100vh (mobile browser chrome clips 100vh).
files assets -g '*.css' | while IFS= read -r file; do
  perl -0777 -ne '
    my @lines = split /\n/, $_, -1;
    s{/\*.*?\*/}{ (my $c = $&) =~ s/[^\n]/ /g; $c }gse;
    my %seen;
    while (/\b100vh\b/gi) {
      my $line = 1 + (substr($_, 0, $-[0]) =~ tr/\n//);
      next if $seen{$line}++;
      my $orig = $lines[$line - 1] // "";
      next if $orig =~ /style-check:\s*allow viewport\s+—\s+\w/;
      (my $shown = $orig) =~ s/^\s+//;
      print "$ARGV:$line:$shown\n";
    }
  ' "$file"
done | emit viewport

# One shared canvas_island per site, and WebGPU islands share one page device instead of
# calling raw `vgpu` `init()` independently.
canvas_islands=$(files assets -g 'canvas_island.{ts,tsx,js,mjs}' | sort || true)
if [ -n "$canvas_islands" ]; then
  count=$(printf '%s\n' "$canvas_islands" | wc -l | tr -d ' ')
  if [ "$count" -gt 1 ]; then
    printf '%s\n' "$canvas_islands" | sed -n '2,$p' | while IFS= read -r dup; do
      echo "${dup}:1:duplicate canvas_island — keep one shared module"
    done | emit vgpu
  fi
fi

files assets -g '*.{ts,tsx,js,mjs}' -g '!*.test.*' -g '!*device*.{ts,tsx,js,mjs}' -g '!canvas_island.{ts,tsx,js,mjs}' | while IFS= read -r file; do
  perl -0777 -ne '
    my @lines = split /\n/, $_, -1;
    while (/import\s*\{[^}]*\binit\b[^}]*\}\s*from\s*["'\'']vgpu["'\'']/gs) {
      my $line = 1 + (substr($_, 0, $-[0]) =~ tr/\n//);
      my $orig = $lines[$line - 1] // "";
      next if $orig =~ /style-check:\s*allow vgpu\s+—\s+\w/;
      (my $shown = $orig) =~ s/^\s+//;
      print "$ARGV:$line:$shown\n";
    }
  ' "$file"
done | emit vgpu

# Icons are Lucide through the shared component: any other <svg> is artwork marked
# aria-hidden or a logo that names itself (role="img").
files lib -g '*.{ex,heex}' | while IFS= read -r file; do
  perl -0777 -ne '
    while (/<svg(?=[\s>\/])((?:[^>{]|\{[^}]*\})*)>/g) {
      my $attrs = $1;
      my $line = 1 + (substr($_, 0, $-[0]) =~ tr/\n//);
      next if $attrs =~ /\baria-hidden(?:="true"|=\{true\}|(?=[\s\/]|$))/ or $attrs =~ /\brole="img"/;
      print "$ARGV:$line:<svg without aria-hidden or role=\"img\"\n";
    }
  ' "$file"
done | emit icon

# Product names: Keyfleet has one capital letter.
search . 'KeyFleet' | emit name

# Page words never say how a page is built. Only the words a person reads are checked:
# tags, attributes, expressions and comments are left out.
files lib -g '*.heex' | while IFS= read -r file; do
  perl -0777 -ne '
    my @lines = split /\n/, $_, -1;
    my $text = $_;
    my $blank = sub { (my $s = shift) =~ s/[^\n]/ /g; $s };
    $text =~ s/(<%!--.*?--%>|<!--.*?-->|<%.*?%>)/$blank->($1)/gse;
    $text =~ s/(<(script|style)\b.*?<\/\2>)/$blank->($1)/gsie;
    $text =~ s/(\{(?:[^{}]++|(?1))*\})/$blank->($1)/gse;
    $text =~ s/(<\/?[A-Za-z.:][^>]*>)/$blank->($1)/gse;
    while ($text =~ /\b(liveview|fallback|websocket|hook|endpoint)\b/gi) {
      my $line = 1 + (substr($text, 0, $-[0]) =~ tr/\n//);
      (my $shown = $lines[$line - 1]) =~ s/^\s+//;
      print "$ARGV:$line:$shown\n";
    }
  ' "$file"
done | emit words

if [ -s "$found" ]; then
  cat "$found"
  echo "style check: $(wc -l <"$found" | tr -d " ") breaks" >&2
  exit 1
fi
