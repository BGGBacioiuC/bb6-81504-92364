(* Optional integration with the subtree predicate of the BB(6)
   enumerator. This does not rebuild or assume the enumeration. *)
From Coq Require Import String List Bool.
From BusyCoq Require Import Individual62 Enumerate62Proof BB6Pair.
Local Close Scope sym_scope.
Local Open Scope string_scope.

Module PairRoots.
Module E := Enumerate62Proof.Enumerate62Proof.

Definition code231 := "1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD".
Definition code254 := "1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB".
Definition required (s : string) := E.subtree_known (TM_from_str s).

(* A completion agrees at each already specified transition.
   Apply BusyCoq's child_nonhalt in the individual semantics. *)
Lemma covered m : ~ E.I.halts m E.I.c0 -> E.subtree_known m.
Proof.
 intros H u Hu. right. exact (Individual62.Enumerate.child_nonhalt u m E.I.c0 Hu H).
Qed.

Theorem root231 : required code231.
Proof. exact (covered _ M81504.nonhalt). Qed.
Theorem root254 : required code254.
Proof. exact (covered _ M92364.nonhalt). Qed.

Definition keep s := negb (String.eqb s code231 || String.eqb s code254).
Definition remaining (xs : list string) := filter keep xs.

(* Can be applied directly to the list argument of
   TNF62Full.bb6_from_holdouts. Other entries still need their own proofs. *)
Theorem restore xs :
 Forall required (remaining xs) -> Forall required xs.
Proof.
 rewrite !Forall_forall. intros H s Hin.
 destruct (String.eqb_spec s code231) as [->|H1]. { exact root231. }
 destruct (String.eqb_spec s code254) as [->|H2]. { exact root254. }
 apply H. unfold remaining. rewrite filter_In. split. { exact Hin. }
 unfold keep. apply String.eqb_neq in H1. apply String.eqb_neq in H2.
 now rewrite H1, H2.
Qed.

Theorem reduce xs :
 (Forall required xs -> forall m, E.I.halts m E.I.c0 \/ ~ E.I.halts m E.I.c0) ->
 Forall required (remaining xs) ->
 forall m, E.I.halts m E.I.c0 \/ ~ E.I.halts m E.I.c0.
Proof. intros original H. exact (original (restore xs H)). Qed.
Print Assumptions restore.
End PairRoots.
