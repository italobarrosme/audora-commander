#!/usr/bin/env perl
# Receita única para runtime e prova de fio; somente dados fixos, sem configuração pessoal.
use strict;
use warnings;
use JSON::PP;
use Digest::SHA qw(sha256_hex);
use File::Basename qw(dirname);
use File::Spec;
use Cwd qw(abs_path);
my $json=JSON::PP->new->canonical->utf8;
sub bytes { my($p)=@_;open my $f,'<:raw',$p or die "perfil indisponível\n";local $/;return <$f>; }
my $script=__FILE__; $script =~ s!\\!/!g;
my $self=abs_path($script);
my $template=File::Spec->catfile(dirname(dirname($self)),'templates','dream-codex-profile.json');
my $raw=bytes($template);
my $profile=$json->decode($raw);
my $hash=sha256_hex("audora-codex-profile-v1\0".bytes($self)."\0".$raw."\0".bytes(File::Spec->catfile(dirname($self),'dream-codex'))."\0".bytes(File::Spec->catfile(dirname($self),'dream-codex.mjs')));
my $cmd=shift(@ARGV)//'';
if($cmd eq '--describe' && !@ARGV) {
  print $json->encode({profile_sha256=>$hash,supported_cli_version=>$profile->{supported_cli_version},max_raw_bytes=>$profile->{max_raw_bytes},max_request_bytes=>$profile->{max_request_bytes}}),"\n";exit 0;
}
die "uso: --describe | --build DIR MODEL ROLE\n" unless $cmd eq '--build' && @ARGV==3;
my($base,$model,$role)=@ARGV;
die "modelo inválido\n" unless $model =~ /\A[A-Za-z0-9][A-Za-z0-9_.:\/-]{0,119}\z/;
die "papel inválido\n" unless exists $profile->{roles}{$role};
$base =~ s!\\!/!g;
my $resolved_base=abs_path($base)//die "diretório do perfil ausente\n";
$base=$resolved_base unless $base =~ /\A[A-Za-z]:\//;
my $catalog=File::Spec->catfile($base,'model-catalog.json');
my $schema=File::Spec->catfile($base,'output-schema.json');
$profile->{catalog_model}{slug}=$model;
for my $entry ([$catalog,{models=>[$profile->{catalog_model}]}],[$schema,$profile->{roles}{$role}{output_schema}]) {
  open my $f,'>:raw',$entry->[0] or die "recurso do perfil indisponível\n";print $f $json->encode($entry->[1]),"\n";close $f or die "recurso não durável\n";
}
my @args=('--no-daemon','exec','--ignore-user-config','--ignore-rules','--ephemeral','--strict-config','--json','--sandbox','read-only','--skip-git-repo-check','--color','never','--model',$model,'--output-schema',$schema);
my %config=(%{$profile->{config}},model_catalog_json=>$catalog,developer_instructions=>$profile->{roles}{$role}{instructions});
for my $key (sort keys %config) {
  my $value=$config{$key};
  # JSON escalares/arrays são TOML; tabela vazia é só defesa adicional, nunca limpeza.
  my $toml=ref($value) eq 'HASH'?'{}':JSON::PP->new->canonical->encode($value);
  push @args,'-c',"$key=$toml";
}
push @args,'-';
print $json->encode({profile_sha256=>$hash,supported_cli_version=>$profile->{supported_cli_version},args=>\@args,catalog_file=>$catalog,output_schema_file=>$schema}),"\n";
