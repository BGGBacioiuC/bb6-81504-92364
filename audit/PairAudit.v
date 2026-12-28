(* Checks for the intended statements, independent of the string parser. *)
From BusyCoq Require Import Individual62 BB6PairLoop BB6PairEngine
  BB6PairSound BB6PairEnds BB6Pair.
From Coq Require Import String List.
Import ListNotations.
Close Scope sym.
Open Scope string_scope.
Local Open Scope nat_scope.

Module PairAudit.
Definition table231 (p:state*sym) : option (sym*dir*state) :=
 match p with
 | (A,S0) => Some(S1,R,B) | (A,S1) => Some(S1,R,A)
 | (B,S0) => Some(S0,L,C) | (B,S1) => Some(S0,R,F)
 | (C,S0) => Some(S1,L,D) | (C,S1) => Some(S1,L,C)
 | (D,S0) => Some(S1,R,E) | (D,S1) => Some(S1,L,B)
 | (E,S0) => None         | (E,S1) => Some(S0,R,A)
 | (F,S0) => Some(S1,R,F) | (F,S1) => Some(S0,R,D)
 end.
Definition table254 (p:state*sym) : option (sym*dir*state) :=
 match p with
 | (A,S0) => Some(S1,R,B) | (A,S1) => Some(S1,R,A)
 | (B,S0) => Some(S1,L,C) | (B,S1) => Some(S1,R,E)
 | (C,S0) => None         | (C,S1) => Some(S0,L,D)
 | (D,S0) => Some(S1,L,E) | (D,S1) => Some(S1,L,D)
 | (E,S0) => Some(S0,R,A) | (E,S1) => Some(S0,L,F)
 | (F,S0) => Some(S1,L,F) | (F,S1) => Some(S0,L,B)
 end.

Example explicit_start : c0 = (A, (const S0, S0, const S0)).
Proof. reflexivity. Qed.
Example code231 : TM_to_str M81504.tm =
 "1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD".
Proof. reflexivity. Qed.
Example code254 : TM_to_str M92364.tm =
 "1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB".
Proof. reflexivity. Qed.
Example entries231 : forall q s, M81504.tm (q,s) = table231 (q,s).
Proof. intros [] []; reflexivity. Qed.
Example entries254 : forall q s, M92364.tm (q,s) = table254 (q,s).
Proof. intros [] []; reflexivity. Qed.

Theorem blank231 :
 ~ halts (TM_from_str "1RB1RA_0LC0RF_1LD1LC_1RE1LB_---0RA_1RF0RD")
         (A,(const S0,S0,const S0)).
Proof. exact M81504.nonhalt. Qed.
Theorem blank254 :
 ~ halts (TM_from_str "1RB1RA_1LC1RE_---0LD_1LE1LD_0RA0LF_1LF0LB")
         (A,(const S0,S0,const S0)).
Proof. exact M92364.nonhalt. Qed.

(* Negative controls. Missing words, fuel or reserve cannot be used to
   manufacture a successful result. *)
Import Twins Tiles Evidence Ends.
Example no_unknown_bits : read 1024 hole = None.
Proof. reflexivity. Qed.
Example insufficient_reserve : run 102 key 2 = None.
Proof. vm_compute; reflexivity. Qed.
Example truncated : starts goal_word (o(i(o hole))) = false.
Proof. reflexivity. Qed.
Example insufficient_fuel : travel table 0 L C [white] [] 512 = Error.
Proof. reflexivity. Qed.
Example missing_block : travel table 1 L C [] [] 512 = Error.
Proof. reflexivity. Qed.
Example no_credit : confirms [] (Ok [] 511) = false.
Proof. vm_compute; reflexivity. Qed.
Example no_output : confirms [] Error = false.
Proof. reflexivity. Qed.
Example different_blocks : matches [white] [make_block (repeat S0 width)] = false.
Proof. vm_compute; reflexivity. Qed.
Example wrong_endpoint : reached [white] = false.
Proof. vm_compute; reflexivity. Qed.

(* State the short rewrite in the orientation of the diagram, right
   before processing the first of the three fixed bits of the word. *)
Definition before_last :=
 match run 101 key 3 with Some (w,_) => w | None => hole end.
Lemma first102 : run 101 key 3 = Some (before_last,26).
Proof. vm_compute; reflexivity. Qed.
Lemma lastD : read 1024 before_last = Some (rd,prefix key added).
Proof. vm_compute; reflexivity. Qed.
Theorem normalized t b :
 visit (entry t) (1+b) -[Twins.tm]->+
 visit (entry (plug added t)) (26+b).
Proof.
 assert (R:visit (entry t) (S b) -[Twins.tm]->+ at_word key 3 t b) by raw 3.
 pose proof (run_ok _ _ _ _ _ t b first102) as H.
 pose proof (enter _ _ 25 t b lastD) as J.
 cbn [plug] in J. rewrite plug_prefix in J.
 exact (progress_trans _ _ _ _ R (progress_trans _ _ _ _ H J)).
Qed.

(* Verify the 50 visits and the two other action counts. *)
Fixpoint actions k w n : nat * nat * nat :=
 match k with
 | 0 => (0,0,0)
 | S j =>
   match act w n, read 1024 w with
   | Some (v,m), Some (s,_) =>
     let '(a,f,d) := actions j v m in
     match s with
     | ra => (S a,f,d)
     | rf => (a,S f,d)
     | rd => (a,f,S d)
     end
   | _,_ => (0,0,0)
   end
 end.
Example counts : actions 103 key 3 = (22,31,50).
Proof. vm_compute; reflexivity. Qed.
Print Assumptions normalized.
Example warmup_visits : snd (actions 1757 initial_word 3) = 998.
Proof. vm_compute; reflexivity. Qed.

Fixpoint crop (k:nat) (w:word) := match k,w with
 | S n,o x => o (crop n x)
 | S n,i x => i (crop n x)
 | _,_ => hole end.
Example too_short : run 102 (crop 118 key) 3 = None.
Proof. vm_compute; reflexivity. Qed.

Check M81504.nonhalt.
Check M92364.nonhalt.
Print Assumptions Twins.forever.
Print Assumptions blank231.
Print Assumptions blank254.
End PairAudit.
