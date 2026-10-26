#include "NexoControls.h"
#include <cassert>
#include <iostream>
// Portable controls checks against godot/scripts/controls.gd and boss_bar.gd.
int main()
{
    using namespace NexoControls;
    Bindings B = Bindings::Defaults();
    // Defaults match Config/DefaultInput.ini.
    assert(B.KeysOf("forward").size() == 2 && B.KeysOf("forward")[0] == "W" && B.KeysOf("jump")[0] == "SpaceBar");
    assert(Find("menu") == nullptr && Find("dash") && std::string(Find("dash")->Mapping) == "Dash" && Find("left")->Scale == -1);
    // Glyphs follow the device.
    assert(Glyph(B, Device::Keyboard, "interact") == "E" && Glyph(B, Device::Keyboard, "jump") == "Leertaste");
    assert(Glyph(B, Device::Gamepad, "interact") == "B" && Glyph(B, Device::Touch, "cast") == "Wirken" && Glyph(B, Device::Keyboard, "nope") == "?");
    // Rebinding moves a key and frees it elsewhere.
    std::vector<std::string> Freed = B.Assign("interact", "Q");
    assert(Freed.size() == 1 && Freed[0] == "cast" && B.KeysOf("interact").size() == 1 && B.KeysOf("interact")[0] == "Q" && B.KeysOf("cast").empty());
    assert(Glyph(B, Device::Keyboard, "cast") == "–");
    assert(Confirmation("interact", "Q", Freed) == "Interagieren · Anker liegt jetzt auf Q. Frei geworden: Gewählte Fähigkeit");
    // A direction keeps a single key after rebinding; arrows freed from others.
    Freed = B.Assign("forward", "Up");
    assert(Freed.empty() && B.KeysOf("forward").size() == 1);
    // Escape and unknown actions are refused.
    bool Accepted = true;
    assert(B.Assign("jump", "Escape", &Accepted).empty() && !Accepted && B.KeysOf("jump")[0] == "SpaceBar");
    assert(B.Assign("menu", "M", &Accepted).empty() && !Accepted);
    // Boss bar ghost trails damage at .35 per second and snaps up on heals.
    assert(Ghost(1., .6, 1.) > .64 && Ghost(1., .6, 1.) < .66 && Ghost(.7, .6, 10.) == .6 && Ghost(.5, .8, .1) == .8 && Ghost(1., -1., 0.) == 1.);
    std::cout << "PASS controls: defaults, device glyphs, rebinding with conflict release, reserved Escape, boss bar ghost\n";
    return 0;
}
