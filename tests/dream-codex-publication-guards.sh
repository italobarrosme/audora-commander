#!/usr/bin/env bash
# Somente fixtures do chamador; reidentifica toda a prova, não quebra hash antigo.
dream_codex_publication_guards() {
  local mutation initial_guard
  initial_guard="$(sha256sum < "$project/PRD.md")"
  for mutation in executor-provider identity-schema identity-provider executor-mode executor-model executor-offline-hash identity-budget claude-valid report-schema report-protocol; do
    perl -MJSON::PP -MDigest::SHA=sha256_hex -e '
      my($kind,$input,$proposal_file,$output)=@ARGV;
      my$j=JSON::PP->new->canonical->utf8;
      sub hash {sha256_hex($j->encode($_[0]))}
      open my$in,"<:raw",$input or die$!;local$/;my$d=$j->decode(<$in>);close$in;
      my$r=$d->{proof}{generation_run};my$i=$r->{identity};
      if($kind eq "executor-provider"){$i->{executor}{provider}="codex"}
      elsif($kind eq "identity-schema"){$i->{schema_version}=2}
      elsif($kind eq "identity-provider"){$i->{provider}="codex"}
      elsif($kind eq "executor-mode"){$i->{executor}{mode}="codex-exec"}
      elsif($kind eq "executor-model"){$i->{executor}{model}="sonnet-alias-unverified"}
      elsif($kind eq "executor-offline-hash"){$i->{executor}{offline_sha256}=undef}
      elsif($kind eq "identity-budget"){$i->{max_budget_usd}=undef}
      elsif($kind eq "claude-valid"){$i->{executor}={adapter_version=>"1.0.0",mode=>"claude-bare",model=>"sonnet-alias-unverified",cli=>"historical-claude",offline_sha256=>undef}}
      elsif($kind eq "report-schema"){$d->{schema_version}=2}
      elsif($kind eq "report-protocol"){$d->{manifest}{protocol}="audora-dream-evals-v2"}
      else{die "unknown mutation"}
      $r->{id}=hash($i);
      for my$n(0..$#{$r->{calls}}){my$c=$r->{calls}[$n];$c->{id}=hash({run=>$r->{id},ordinal=>$n,role=>$c->{role},request_sha256=>$c->{request_sha256}})}
      for my$p(@{$d->{proof}{proposals}{proposals}}){$p->{run_id}=$r->{id};delete$p->{id};$p->{id}=hash($p)}
      $r->{proposals_sha256}=hash($d->{proof}{proposals});
      my$p=$d->{proof}{proposals}{proposals}[0];
      $d->{proposal}{id}=$p->{id};$d->{proposal}{run_id}=$r->{id};
      $d->{provenance}{generation_run_sha256}=hash($r);
      delete$d->{id};$d->{id}=hash($d);
      open my$pf,">:raw",$proposal_file or die$!;print$pf $j->encode($p);close$pf;
      open my$ef,">:raw",$output or die$!;print$ef $j->encode($d);close$ef;
    ' "$mutation" "$SP/evaluation.json" "$SP/guard-proposal.json" "$SP/guard-evaluation.json"
    assert_eq 0 "$?" "dreaming-codex/5: prova $mutation reidentificada sem erro"
    runstore prepare-proposal --root "$project" --proposal-file "$SP/guard-proposal.json" --evaluation-file "$SP/guard-evaluation.json" --no-recover
    case "$mutation" in
      claude-valid) assert_eq 0 "$code" 'dreaming-codex/5: preserva executor Claude histórico v1 coerente' ;;
      report-schema) assert_eq 2 "$code" 'dreaming-codex/5: relatório schema2 continua recusado'
        assert_contains "$out" 'invalid_dream_evaluation' 'dreaming-codex/5: schema2 recusado no contrato do relatório' ;;
      report-protocol) assert_eq 2 "$code" 'dreaming-codex/5: relatório protocol2 continua recusado'
        assert_contains "$out" 'evaluation_config_mismatch' 'dreaming-codex/5: protocol2 recusado na configuração do relatório' ;;
      *) assert_eq 2 "$code" "dreaming-codex/5: recusa identidade $mutation mesmo com hashes recalculados"
        assert_contains "$out" 'invalid_generation_identity' "dreaming-codex/5: causa explícita da recusa $mutation" ;;
    esac
    assert_eq "$initial_guard" "$(sha256sum < "$project/PRD.md")" "dreaming-codex/5: recusa $mutation preserva alvo"
  done
}
