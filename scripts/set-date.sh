#!/bin/bash
# 公開日に合わせて、日付を1回で書き換える。
#   使い方: scripts/set-date.sh YYYY-MM-DD
# 使うのはこの変更を公開する前だけ。公開したらこのファイルを消す。
# 変えるのは次の3か所だけ。プライバシーポリシーの適用開始日と、過去の改訂履歴は変えない。
#   - 8ページの「最終更新日」/ "Last updated"
#   - 利用規約2ページの「適用開始日」/ "Effective"
#   - 6ページ（サポート以外）の改訂履歴のうち、問い合わせ先を futari@yoicove.com に変えた行
# 1ページでも該当箇所が1つに決まらなければ、何も書き換えずに止まる。
set -euo pipefail
cd "$(dirname "$0")/.."

exec perl - "$@" <<'PERL'
use strict;
use warnings;
use Time::Local;

my $new = shift // '';
die "使い方: scripts/set-date.sh YYYY-MM-DD\n"
  unless !@ARGV && $new =~ /\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/;
my ($y, $m, $d) = ($1, $2, $3);
eval { timegm(0, 0, 0, $d, $m - 1, $y); 1 } or die "実在しない日付です: $new\n";

my $date = qr/[0-9]{4}-[0-9]{2}-[0-9]{2}/;
my %updated = (ja => '最終更新日: ', en => 'Last updated: ');
my %effective = (ja => ' ・ 適用開始日: ', en => ' ・ Effective: ');
my %history = (
    ja => ': 問い合わせ先を futari@yoicove.com に変更</li>',
    en => ': Changed the contact address to futari@yoicove.com.</li>',
);

my %out;
for my $doc (qw(privacy terms tokushoho support)) {
    for my $lang (qw(ja en)) {
        my $file = "legal/$doc/$lang/index.html";
        open my $in, '<:raw', $file or die "$file を開けません: $!\n";
        my $html = do { local $/; <$in> };
        close $in;

        my $n = $html =~ s/(<div class="sub">\Q$updated{$lang}\E)$date/$1$new/g;
        die "$file: 最終更新日が1か所に決まりません\n" unless $n == 1;
        if ($doc eq 'terms') {
            $n = $html =~ s/(<div class="sub">\Q$updated{$lang}$new$effective{$lang}\E)$date/$1$new/g;
            die "$file: 適用開始日が1か所に決まりません\n" unless $n == 1;
        }
        if ($doc ne 'support') {
            $n = $html =~ s/(<li>)$date(\Q$history{$lang}\E)/$1$new$2/g;
            die "$file: 改訂履歴の行が1つに決まりません\n" unless $n == 1;
        }
        $out{$file} = $html;
    }
}

for my $file (sort keys %out) {
    open my $fh, '>:raw', $file or die "$file に書けません: $!\n";
    print {$fh} $out{$file};
    close $fh or die "$file に書けません: $!\n";
}
print scalar(keys %out), "ページの日付を $new にしました。git diff で確かめてください。\n";
PERL
