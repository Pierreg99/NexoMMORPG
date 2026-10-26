#include "NexoHeroes.h"
#include <cassert>
#include <iostream>
// Portable hero class checks against godot/scripts/heroes.gd; values follow Content/Data/heroes.json.
int main()
{
    using namespace NexoHeroes;
    const auto Near = [](double A, double B) { return std::abs(A - B) < 1e-9; };
    HeroClass Berserker;
    Berserker.Id = "Berserker"; Berserker.Stat.Health = 1.1; Berserker.Stat.Damage = 1.15; Berserker.Stat.Armor = -.05;
    Berserker.Trait = {"Blutrausch", "low_health_damage", "", 1.35, .4};
    Berserker.Signature.Pulses = 3; Berserker.Signature.Interval = .35; Berserker.Signature.Radius = 4.5;
    HeroClass Paladin;
    Paladin.Id = "Paladin"; Paladin.Stat.Health = 1.25; Paladin.Stat.Armor = .12;
    Paladin.Trait = {"Gottesschild", "last_stand", "", 2, 60};
    HeroClass Shadowblade;
    Shadowblade.Id = "Shadowblade"; Shadowblade.Stat.Damage = 1.05;
    Shadowblade.Trait = {"Hinterhalt", "ambush", "", 1.8, 0};
    Shadowblade.Signature.Dash = 6; Shadowblade.Signature.Damage = 50;
    HeroClass Ranger;
    Ranger.Id = "Ranger"; Ranger.Trait = {"Adlerauge", "radius", "", 1.25, 0}; Ranger.Signature.Cone = 50; Ranger.Signature.Radius = 14;
    HeroClass Healer;
    Healer.Id = "Healer"; Healer.Trait = {"Lebensquell", "regen", "", 3, 3};
    const std::vector<HeroClass> All{Berserker, Paladin, Shadowblade, Ranger, Healer};
    assert(Find(All, "Paladin") && !Find(All, "Nobody"));
    // Stats.
    assert(MaxHealth(&Paladin, 100) == 125 && MaxHealth(&Berserker, 108) == 119 && MaxHealth(nullptr, 100) == 100);
    assert(Near(AbilityRadius(&Ranger, 6), 7.5) && Near(AbilityRadius(&Paladin, 6), 6));
    // Blutrausch only below 40 % health; the damage stat always.
    HitContext Calm{100, 110, 50, 100, false, false}, Wounded{30, 110, 50, 100, false, false};
    assert(Near(Outgoing(&Berserker, 10, Calm), 11.5) && Near(Outgoing(&Berserker, 10, Wounded), 11.5 * 1.35));
    // Hinterhalt: unhurt targets only.
    assert(Near(Outgoing(&Shadowblade, 10, HitContext{100, 100, 100, 100, false, false}), 10 * 1.05 * 1.8) && Near(Outgoing(&Shadowblade, 10, Calm), 10.5));
    // Armor and Gottesschild once per minute; negative armor takes more.
    Incoming Hit = Receive(&Paladin, 50, 5, 125, 100, -1000);
    assert(Hit.LastStand && Near(Hit.Damage, 4));
    Hit = Receive(&Paladin, 50, 5, 125, 130, 100);
    assert(!Hit.LastStand && Near(Hit.Damage, 44));
    assert(Near(Receive(&Berserker, 20, 100, 110, 0, 0).Damage, 21));
    // Regeneration after three quiet seconds.
    assert(Regen(&Healer, 2.9, 1) == 0 && Near(Regen(&Healer, 3, .5), 1.5) && Regen(&Paladin, 10, 1) == 0);
    // Cones and circles.
    assert(Covers(0, 0, 0, 1, 14, 50, 0, 10) && !Covers(0, 0, 0, 1, 14, 50, 6, 3) && !Covers(0, 0, 0, 1, 14, 50, 0, 15) && Covers(0, 0, 0, 1, 5, 0, -3, -3));
    // Pulses: three whirls, a dash lands after .2 s.
    const std::vector<double> Whirl = PulseTimes(Berserker.Signature), Leap = PulseTimes(Shadowblade.Signature);
    assert(Whirl.size() == 3 && Near(Whirl[2], .75) && Leap.size() == 1 && Near(Leap[0], .2));
    assert(Experience(&Berserker, 40) == 40);
    std::cout << "PASS heroes: stats, rage, ambush, armor, last stand, regen, cones and pulses\n";
    return 0;
}
