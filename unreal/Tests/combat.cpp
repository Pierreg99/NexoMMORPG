#include "NexoCombatTuning.h"
#include <cassert>
#include <iostream>
// Portable combat tuning checks against godot/scripts/combat_rules.gd, combat.gd and game.gd _attack_step.
int main()
{
    using namespace NexoCombatTuning;
    const auto Near = [](double A, double B) { return std::abs(A - B) < 1e-9; };
    assert(Abilities().size() == 9 && AbilityFor(-3).Damage == 24 && AbilityFor(42).Damage == 48);
    assert(AbilityFor(0).Burn == 2.5 && AbilityFor(1).Push == 3 && AbilityFor(2).Slow == 3 && AbilityFor(3).Root == 4);
    assert(AbilityFor(4).Phase == .55 && AbilityFor(5).Push == -2 && AbilityFor(6).Arrive && AbilityFor(7).Echo && AbilityFor(7).Root == 1);
    assert(Near(CooldownScale(1), 1) && Near(CooldownScale(11), .9) && Near(CooldownScale(30), .75) && Near(CooldownScale(99), .75));
    // Burns: six ticks, one per update, refilled by a new ignite.
    assert(BurnTicks() == 6);
    Burn B; Ignite(B, false, 4, 10);
    assert(!BurnStep(B, 10.4, true) && BurnStep(B, 10.5, true) && !BurnStep(B, 10.5, true));
    int Ticks = 1;
    for (double T = 10.5; T < 20; T += .02) if (BurnStep(B, T, true)) ++Ticks;
    assert(Ticks == 6 && BurnFinished(B, true));
    Burn R; Ignite(R, false, 4, 0); BurnStep(R, .5, true); Ignite(R, true, 99, .6);
    assert(R.Ticks == 6 && R.Damage == 4 && !BurnStep(R, 1, false));
    // Push and pull: pulls stop 1.3 m from the caster.
    assert(PushDisplacement(3, 5) == 3 && PushDisplacement(-2, 6) == -2 && Near(PushDisplacement(-2, 2), -.7) && PushDisplacement(-2, 1) > 0);
    assert(Near(ArmorReduction(2), .08) && Near(ArmorReduction(9), .16) && ArmorReduction(-1) == 0);
    // Telegraph: wind-up at 1.9 m, strike .45 s later within 2.4 m, missed outside, root cancels.
    Telegraph T;
    assert(AttackStep(T, 0, 0, 1.2, 1.4, true, true) == Step::WindUp);
    assert(AttackStep(T, .3, 0, 1.2, 1.4, true, true) == Step::Committed);
    assert(AttackStep(T, .46, 0, 2.3, 1.4, true, true) == Step::Strike);
    assert(AttackStep(T, 1.0, 0, 1.2, 1.4, true, true) == Step::Idle);
    assert(AttackStep(T, 1.5, 0, 1.2, 1.4, true, true) == Step::WindUp);
    assert(AttackStep(T, 1.96, 0, 3.2, 1.4, true, true) == Step::Missed);
    assert(AttackStep(T, 3, 0, 2.0, 1.4, true, true) == Step::Idle);
    assert(AttackStep(T, 3, 0, 1.0, 1.4, false, true) == Step::Idle);
    Telegraph Rooted; AttackStep(Rooted, 0, 0, 1, 1.4, true, true);
    assert(AttackStep(Rooted, .2, 5, 1, 1.4, true, true) == Step::Idle && Rooted.StrikeAt < 0);
    assert(Alerted(8, 7.9) && !Alerted(8, 8) && CampAlertSeconds == 8);
    // Melee rules.
    assert(NextStep(-1, 0) == 0 && NextStep(0, .2) == 1 && NextStep(1, .45) == 2 && NextStep(2, 0) == 0 && NextStep(0, .46) == 0);
    const Weapon& Glaive = WeaponFor("item-hellglaive");
    assert(IsWeapon("item-riftblade") && !IsWeapon("unarmed") && !IsWeapon("item-potion") && &WeaponFor("bogus") == &Weapons()[0]);
    assert(LightDamage(Glaive, 7, 1) == 42 && Near(HeavyDamage(Glaive, 1, 1), 42 * 2.6) && Near(HeavyDamage(Glaive, 0, 1.5), 42 * 1.6 * 1.5));
    assert(ChargeFor(.2) == 0 && Near(ChargeFor(.65), .5) && ChargeFor(3) == 1);
    assert(InArc(0, 0, 0, 1, 0, 2, 2.3, 1.9) && !InArc(0, 0, 0, 1, 0, -2, 2.3, 1.9) && InArc(0, 0, 0, 1, 0, -.2, 2.3, 1.9) && !InArc(0, 0, 0, 1, 0, 3, 2.3, 1.9));
    const Guard Parry = Guarded(20, true, .1, 0, 1, 0, 1, false), Block = Guarded(20, true, 1, 0, 1, 0, 1, true), Back = Guarded(20, true, 1, 0, 1, 0, -1, false);
    assert(Parry.Parry && Parry.Damage == 0 && Near(Block.Damage, 3) && Near(Block.Stamina, 24) && !Back.Blocked && Back.Damage == 20);
    assert(!DodgeInvulnerable(.03) && DodgeInvulnerable(.04) && DodgeInvulnerable(.3) && !DodgeInvulnerable(.31));
    assert(Regen(50, .5, 1) == 50 && Regen(50, .6, 1) == 76 && Regen(90, 2, 1) == 100);
    const Guard Open = Guarded(20, false, 0, 0, 1, 0, 1, false);
    assert(ResolveIncoming(20, 1, 2, 0, false, 0, Open, 0).Result == Outcome::Shielded);
    assert(ResolveIncoming(20, 1, 0, 2, false, 0, Open, 0).Result == Outcome::Phased);
    assert(ResolveIncoming(20, 1, 0, 0, true, .1, Open, 0).Result == Outcome::Dodged);
    assert(ResolveIncoming(20, 1, 0, 0, false, 0, Parry, 0).Result == Outcome::Parried);
    assert(Near(ResolveIncoming(20, 1, 0, 0, false, 0, Open, 2).Damage, 18.4));
    std::cout << "PASS combat tuning: nine ability modes, cooldown scale, six burn ticks, push/pull, armor, telegraphed strikes, camp alert, melee combos, guard/parry, dodge frames and stamina\n";
}
