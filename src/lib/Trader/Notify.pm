package Trader::Notify;

use strict;
use warnings;
use Encode qw(encode);
use Mojo::UserAgent;

use Exporter 'import';
our @EXPORT_OK = qw(send_ntfy default_ntfy_url);

use constant DEFAULT_NTFY_URL      => 'https://ntfy.sh/defaria-aitrader-d78d1c0b4c2a';
use constant DEFAULT_DASHBOARD_URL => 'https://defaria.com/aitrader/';

=head1 NAME

Trader::Notify - Push notification helpers (ntfy.sh) for AI Trader

=head1 DESCRIPTION

Provides a lightweight HTTP POST wrapper around C<ntfy.sh> using
L<Mojo::UserAgent> so Layer 3 scripts can dispatch mobile/desktop push alerts
without external dependencies.

=cut

sub default_ntfy_url {
    return exists $ENV{NTFY_URL} ? $ENV{NTFY_URL} : DEFAULT_NTFY_URL;
}

sub send_ntfy {
    my (%args) = @_;

    my $url = exists $args{url} ? $args{url} : default_ntfy_url();
    return (1, 'disabled') unless defined $url && $url =~ /\S/;

    my $message = $args{message} // '';
    return (0, 'empty message') unless $message =~ /\S/;

    my $title    = $args{title} // 'AI Trader Alert';
    my $click    = $args{click} // ($ENV{DASHBOARD_URL} // DEFAULT_DASHBOARD_URL);
    my $tags     = $args{tags}  // 'chart_with_upwards_trend';
    my $priority = $args{priority};

    my $headers = {
        'Content-Type' => 'text/plain; charset=utf-8',
        'Title'        => $title,
    };
    $headers->{'Click'}    = $click    if defined $click && $click ne '';
    $headers->{'Tags'}     = $tags     if defined $tags  && $tags  ne '';
    $headers->{'Priority'} = $priority if defined $priority && $priority ne '';

    my $ok  = 0;
    my $err = '';

    eval {
        my $ua = Mojo::UserAgent->new;
        $ua->connect_timeout(5);
        $ua->request_timeout(10);

        my $body_bytes = encode('UTF-8', $message);
        my $tx = $ua->post($url => $headers => $body_bytes);
        my $res = $tx->result;
        if ($res->is_success) {
            $ok = 1;
        } else {
            $err = sprintf('HTTP %s %s', $res->code // '?', $res->message // 'request failed');
        }
        1;
    } or do {
        $err = $@ || 'unknown error';
        $err =~ s/\s+$//;
    };

    return ($ok, $err);
}

1;
