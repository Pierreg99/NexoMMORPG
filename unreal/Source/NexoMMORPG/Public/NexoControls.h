#pragma once
// Engine-independent port of the input comfort rules of godot/scripts/controls.gd and boss_bar.gd for the
// Unreal action set: rebindable keyboard keys (a key moves to the new action and leaves the old one),
// button prompts for the device in use (keyboard and mouse, gamepad, touch) and the boss bar's trailing
// damage ghost. Keys are Unreal FKey names. Also compiled by unreal/Tests/controls.cpp.
#include <algorithm>
#include <array>
#include <map>
#include <string>
#include <vector>

namespace NexoControls
{
    enum class Device { Keyboard, Gamepad, Touch };

    struct Action
    {
        const char* Id;
        const char* Name;      // German label in the "Tasten" menu
        const char* Mapping;   // Config/DefaultInput.ini action or axis name
        double Scale;          // 0 for an action mapping, +-1 for the direction on an axis
        std::array<const char*, 2> Defaults;
        const char* Pad;       // gamepad glyph
        const char* Touch;     // touch button caption
    };

    // Rebindable actions in menu order; Escape stays on the menu so it can always be reached.
    inline const std::array<Action, 12>& Actions()
    {
        static const std::array<Action, 12> List{{
            {"forward", "Vorwärts", "MoveForward", 1, {{"W", "Up"}}, "Linker Stick", "Stick"},
            {"back", "Rückwärts", "MoveForward", -1, {{"S", "Down"}}, "Linker Stick", "Stick"},
            {"left", "Links", "MoveRight", -1, {{"A", "Left"}}, "Linker Stick", "Stick"},
            {"right", "Rechts", "MoveRight", 1, {{"D", "Right"}}, "Linker Stick", "Stick"},
            {"jump", "Springen", "Jump", 0, {{"SpaceBar", nullptr}}, "A", "Sprung"},
            {"sprint", "Sprinten", "Sprint", 0, {{"LeftShift", nullptr}}, "L3", "Sprint"},
            {"interact", "Interagieren · Anker", "Interact", 0, {{"E", nullptr}}, "B", "Aktion"},
            {"cast", "Gewählte Fähigkeit", "Cast", 0, {{"Q", nullptr}}, "X", "Wirken"},
            {"dash", "Phasenschritt", "Dash", 0, {{"One", nullptr}}, "RB", "Schritt"},
            {"shield", "Schild", "Shield", 0, {{"Two", nullptr}}, "LB", "Schild"},
            {"classskill", "Klassenfähigkeit", "ClassSkill", 0, {{"G", nullptr}}, "R3", "Klasse"},
            {"photo", "Fotomodus", "Photo", 0, {{"H", nullptr}}, "Back", "Foto"}}};
        return List;
    }
    inline const Action* Find(const std::string& Id)
    {
        for (const Action& A : Actions()) if (Id == A.Id) return &A;
        return nullptr;
    }

    // Readable key names for prompts and the menu.
    inline std::string KeyLabel(const std::string& Key)
    {
        static const std::map<std::string, std::string> Names = {
            {"SpaceBar", "Leertaste"}, {"LeftShift", "Umschalt"}, {"RightShift", "Umschalt rechts"}, {"LeftControl", "Strg"},
            {"RightControl", "Strg rechts"}, {"LeftAlt", "Alt"}, {"Escape", "Esc"}, {"Tab", "Tab"}, {"Enter", "Enter"},
            {"BackSpace", "Rücktaste"}, {"Up", "↑"}, {"Down", "↓"}, {"Left", "←"}, {"Right", "→"}, {"Zero", "0"}, {"One", "1"},
            {"Two", "2"}, {"Three", "3"}, {"Four", "4"}, {"Five", "5"}, {"Six", "6"}, {"Seven", "7"}, {"Eight", "8"}, {"Nine", "9"},
            {"LeftMouseButton", "Linke Maustaste"}, {"RightMouseButton", "Rechte Maustaste"}};
        const auto It = Names.find(Key);
        return It != Names.end() ? It->second : Key;
    }

    struct Bindings
    {
        std::map<std::string, std::vector<std::string>> Keys;

        static Bindings Defaults()
        {
            Bindings B;
            for (const Action& A : Actions())
                for (const char* K : A.Defaults) if (K) B.Keys[A.Id].push_back(K);
            return B;
        }
        const std::vector<std::string>& KeysOf(const std::string& Id) const
        {
            static const std::vector<std::string> None;
            const auto It = Keys.find(Id);
            return It != Keys.end() ? It->second : None;
        }
        // Puts Key on Id alone; other actions holding Key lose it. Returns the ids that gave the key up.
        // Escape is reserved for the menu and is refused (empty result, nothing changes).
        std::vector<std::string> Assign(const std::string& Id, const std::string& Key, bool* Accepted = nullptr)
        {
            std::vector<std::string> Freed;
            const bool Valid = Find(Id) != nullptr && !Key.empty() && Key != "Escape";
            if (Accepted) *Accepted = Valid;
            if (!Valid) return Freed;
            for (auto& [Other, List] : Keys)
            {
                if (Other == Id) continue;
                const auto It = std::find(List.begin(), List.end(), Key);
                if (It == List.end()) continue;
                List.erase(It);
                Freed.push_back(Other);
            }
            Keys[Id] = {Key};
            return Freed;
        }
    };

    // The glyph for an action on a device: the first bound key, the pad button, or the touch caption.
    inline std::string Glyph(const Bindings& B, Device D, const std::string& Id)
    {
        const Action* A = Find(Id);
        if (!A) return "?";
        if (D == Device::Touch) return A->Touch;
        if (D == Device::Gamepad) return A->Pad;
        const auto& Keys = B.KeysOf(Id);
        return Keys.empty() ? "–" : KeyLabel(Keys.front());
    }

    // Confirmation line after a rebind, as in Godot: "<action> liegt jetzt auf <key>. Frei geworden: ...".
    inline std::string Confirmation(const std::string& Id, const std::string& Key, const std::vector<std::string>& Freed)
    {
        const Action* A = Find(Id);
        std::string Line = std::string(A ? A->Name : Id.c_str()) + " liegt jetzt auf " + KeyLabel(Key) + ".";
        for (std::size_t I = 0; I < Freed.size(); ++I)
        {
            const Action* F = Find(Freed[I]);
            Line += (I == 0 ? " Frei geworden: " : ", ") + std::string(F ? F->Name : Freed[I].c_str());
        }
        return Line;
    }

    // Boss bar: the pale damage ghost trails the health ratio at .35 of the bar per second and never lags
    // behind a heal.
    inline double Ghost(double Ghost, double Ratio, double Delta)
    {
        Ratio = std::max(0., std::min(1., Ratio));
        if (Ratio >= Ghost) return Ratio;
        return std::max(Ratio, Ghost - Delta * .35);
    }
}
