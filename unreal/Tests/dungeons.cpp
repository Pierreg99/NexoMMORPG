#include "NexoDungeons.h"
#include <cassert>
#include <cstring>
#include <iostream>
// Portable boss dungeon checks against godot/scripts/dungeons.gd and Content/Data/dungeons.json.
int main()
{
    using namespace NexoDungeons;
    const auto Near = [](double A, double B) { return std::abs(A - B) < 1e-9; };
    // Four gods rotate through the twelve regions; each signature is one of the four attacks.
    assert(std::strcmp(GodFor(0).Id, "aion") == 0 && std::strcmp(GodFor(5).Id, "solara") == 0 && std::strcmp(GodFor(11).Id, "kyrion") == 0);
    for (const God& G : Gods())
    {
        bool bKnown = false;
        for (int I = 0; I < 4; ++I) bKnown = bKnown || std::strcmp(Abilities()[I].Id, G.Signature) == 0;
        assert(bKnown);
    }
    // Health, Hyperform and damage scaling.
    assert(GodHealth(0) == 2400 && GodHealth(11) == 2400 + 320 * 11 && GodHealth(40) == GodHealth(11));
    assert(DragonHealth(3) == 900 + 140 * 3);
    assert(!Enraged(1300, 2400) && Enraged(1100, 2400) && !Enraged(0, 2400));
    assert(Near(Damage(20, 0, false), 20) && Near(Damage(20, 5, false), 28) && Near(Damage(20, 5, true), 35));
    assert(Near(CadenceSeconds(false), 3.4) && Near(CadenceSeconds(true), 3.4 * .65));
    // Rewards: full once, a quarter on repeats.
    const Reward First = RewardFor(2, true), Again = RewardFor(2, false);
    assert(First.Gold == 800 && First.Xp == 720 && First.bArtifact && Again.Gold == 200 && Again.Xp == 180 && !Again.bArtifact);
    // Prismenstrahl: held for the warning, then a full sweep; jumping clears it.
    assert(Near(BeamYaw(1, 4.7, .5, 1), 1) && Near(BeamYaw(1, 4.7, .9 + 1.6, 1), 1 + 2.35) && Near(BeamYaw(1, -4.7, 99, 1), 1 - 4.7));
    assert(BeamHits(0, 8, 0, 0) && !BeamHits(0, 8, .8, 0) && !BeamHits(8, 0, 0, 0) && !BeamHits(0, 30, 0, 0));
    assert(BeamHits(std::sin(.1) * 10, std::cos(.1) * 10, 0, 0) && !BeamHits(std::sin(.4) * 10, std::cos(.4) * 10, 0, 0));
    // Meteors, singularity and time break.
    assert(MeteorTotal(false) == 6 && MeteorTotal(true) == 9 && MeteorHits(2, 2, 0) && !MeteorHits(3, 2, 0) && !MeteorHits(0, 0, 3));
    assert(Near(PullSpeed(5, false, false), 4.5) && Near(PullSpeed(5, true, false), 4.5 * 1.3) && PullSpeed(.5, false, false) == 0 && PullSpeed(5, false, true) == 0);
    assert(NovaHits(8.9, 0) && !NovaHits(9.1, 0) && TimeBreakHits(11) && !TimeBreakHits(12.5));
    // Ability choice: never the same twice in a row, the signature three times as likely.
    const Pool P = ChoicePool("meteorhagel", "prismenstrahl");
    int Signature = 0;
    for (int I = 0; I < P.Size; ++I) { assert(std::strcmp(P.Ids[I], "prismenstrahl") != 0); if (std::strcmp(P.Ids[I], "meteorhagel") == 0) ++Signature; }
    assert(P.Size == 5 && Signature == 3 && ChoicePool("meteorhagel", "meteorhagel").Size == 3 && ChoicePool("zeitbruch", nullptr).Size == 6);
    assert(EchoCount(0) == 2 && EchoCount(6) == 3);
    std::cout << "PASS dungeons: gods, health, Hyperform, rewards, five hyper-abilities and the signature choice\n";
    return 0;
}
