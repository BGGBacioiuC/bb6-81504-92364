(* Specialization to BusyCoq stage 2, commit 33eb6d9.
   This checks the published list and uses no enumeration computation.
   The upstream stage-2 implication is kept as an explicit argument. *)
From Coq Require Import String List Bool.
From BusyCoq Require Import Individual62 S2Core BB6Increment BB6Holdouts BB6Pair.
Local Close Scope sym_scope.
Local Open Scope string_scope.

Module PairStage2.
Definition code231 := "1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD".
Definition code254 := "1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB".

(* December 25 entries 231 and 254 occur at zero-based indices 223 and
   246 in the December 28 stage-2 list. Check the actual strings. *)
Example old_size : List.length final_holdouts = 453.
Proof. vm_compute; reflexivity. Qed.
Example at223 : List.nth 223 final_holdouts "" = code231.
Proof. vm_compute; reflexivity. Qed.
Example at246 : List.nth 246 final_holdouts "" = code254.
Proof. vm_compute; reflexivity. Qed.
Definition required (s : string) := Known (TM_from_str s).
Theorem solved231 : required code231.
Proof. exact (S2Core.forever M81504.nonhalt). Qed.
Theorem solved254 : required code254.
Proof. exact (S2Core.forever M92364.nonhalt). Qed.

Definition keep s := negb (String.eqb s code231 || String.eqb s code254).
Definition after_pair := filter keep final_holdouts.
Example new_size : List.length after_pair = 451.
Proof. vm_compute; reflexivity. Qed.
Example other_three : filter keep stage3_increment = stage3_increment.
Proof. vm_compute; reflexivity. Qed.

Theorem replace_two xs :
 Forall required (filter keep xs) -> Forall required xs.
Proof.
 rewrite !Forall_forall. intros H s Hin.
 destruct (String.eqb_spec s code231) as [->|H1]. { exact solved231. }
 destruct (String.eqb_spec s code254) as [->|H2]. { exact solved254. }
 apply H. rewrite filter_In. split. { exact Hin. }
 unfold keep. apply String.eqb_neq in H1. apply String.eqb_neq in H2.
 now rewrite H1, H2.
Qed.

Lemma reduce_list xs : Correct xs -> Correct (filter keep xs).
Proof. intros original H. apply original. exact (replace_two xs H). Qed.
Theorem reduce : FinalCorrect -> Correct after_pair.
Proof. exact (reduce_list final_holdouts). Qed.

(* Apply this to BB6Stage2.bb6_from_stage2 in a full stage-2 build.
   Both the independent three decisions and the remaining 451 subtrees
   are still needed to conclude decidability for all machines. *)
Theorem from_stage2 :
 (IncrementDecided -> FinalCorrect) ->
 IncrementDecided -> Correct after_pair.
Proof. intros original three. exact (reduce (original three)). Qed.

Check solved231.
Check solved254.
Check old_size.
Check new_size.
Check other_three.
Check from_stage2.
Print Assumptions new_size.
Print Assumptions from_stage2.
End PairStage2.
