#!/usr/bin/env bash
#
# Converte o markdown de um ticket para wiki markup do Jira, que é o que o
# campo description da API v2 renderiza (markdown chega lá como texto
# cru). Cobre o que o template do ms-ticket-generator usa:
#
#   # / ## / ###          -> h1. / h2. / h3.
#   **negrito**           -> *negrito*
#   `código`              -> {{código}}
#   ```lang ... ```       -> {code:lang} ... {code}   (conteúdo intacto; linguagem
#                            que o Jira não colore, como gherkin, vira {code}
#                            sem linguagem — senão ele mostra erro no lugar)
#   | a | b | + |---|     -> || a || b ||  (cabeçalho de tabela)
#   - item / 1. item      -> * item / # item  (dois espaços de recuo = um nível)
#   [texto](url)          -> [texto|url]
#   ---                   -> ----
#
#   scripts/md2jira.sh < ticket.md > ticket.jira
#
# Requer perl.

set -euo pipefail

command -v perl >/dev/null 2>&1 || { echo "'perl' não encontrado no PATH" >&2; exit 2; }

perl -CSD -ne '
  BEGIN { $code = 0; @buf = (); }

  sub inline {
    my $s = shift;
    my @parts = split /(`[^`]*`)/, $s;
    for (@parts) {
      if (/^`([^`]*)`$/) { $_ = "{{$1}}"; next; }
      s/\*\*(.+?)\*\*/*$1*/g;
      s/\[([^\]]+)\]\(([^)\s]+)\)/[$1|$2]/g;
    }
    return join "", @parts;
  }

  # tabela: guarda as linhas até sair dela, para saber qual é o cabeçalho
  sub flush_table {
    return unless @buf;
    my $header = (@buf > 1 && $buf[1] =~ /^\s*\|[\s:|-]+\|\s*$/);
    for my $i (0 .. $#buf) {
      next if $header && $i == 1;
      my $row = $buf[$i];
      $row =~ s/^\s*\|//; $row =~ s/\|\s*$//;
      my @cells = map { my $c = $_; $c =~ s/^\s+|\s+$//g; inline($c eq "" ? " " : $c) } split /\|/, $row, -1;
      my $sep = ($header && $i == 0) ? "||" : "|";
      print $sep, join($sep, @cells), $sep, "\n";
    }
    @buf = ();
  }

  chomp;
  if ($code) {
    if (/^\s*```\s*$/) { print "{code}\n"; $code = 0; } else { print "$_\n"; }
    next;
  }
  if (/^\s*```\s*(\S*)\s*$/) {
    flush_table();
    my $lang = lc $1;
    my %known = map { $_ => 1 } qw(actionscript ada applescript bash c c# c++ cpp css erlang go groovy haskell html java javascript js json lua nyan objc perl php python r rainbow ruby scala sh sql swift visualbasic xml yaml);
    print $known{$lang} ? "{code:$lang}\n" : "{code}\n";
    $code = 1;
    next;
  }
  if (/^\s*\|/) { push @buf, $_; next; }
  flush_table();

  if (/^(#{1,6})\s+(.*)$/)          { print "h", length($1), ". ", inline($2), "\n"; next; }
  if (/^\s*-{3,}\s*$/)              { print "----\n"; next; }
  if (/^(\s*)[-*]\s+(.*)$/)         { print "*" x (1 + int(length($1) / 2)), " ", inline($2), "\n"; next; }
  if (/^(\s*)\d+\.\s+(.*)$/)        { print "#" x (1 + int(length($1) / 2)), " ", inline($2), "\n"; next; }
  print inline($_), "\n";

  END { flush_table(); print "{code}\n" if $code; }
'
