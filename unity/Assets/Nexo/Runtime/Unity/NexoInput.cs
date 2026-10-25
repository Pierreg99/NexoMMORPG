using UnityEngine;
#if ENABLE_INPUT_SYSTEM && NEXO_INPUT_SYSTEM
using UnityEngine.InputSystem;
#endif

namespace Nexo.Unity
{
    /// <summary>Keyboard/mouse, gamepad and on-screen touch controls; uses the Input System package when it is active
    /// and the legacy Input Manager otherwise. Touch buttons set the Touch* fields from the HUD.</summary>
    public static class NexoInput
    {
        public static Vector2 TouchMove;
        public static bool TouchSprint;
        static bool touchJump, touchInteract, touchCast, touchDash, touchShield, touchMenu;

        public static void Press(string action)
        {
            switch (action)
            {
                case "jump": touchJump = true; break;
                case "interact": touchInteract = true; break;
                case "cast": touchCast = true; break;
                case "dash": touchDash = true; break;
                case "shield": touchShield = true; break;
                case "menu": touchMenu = true; break;
            }
        }

        static bool Consume(ref bool flag) { bool value = flag; flag = false; return value; }

        public static void Clear()
        {
            TouchMove = Vector2.zero; TouchSprint = false;
            touchJump = touchInteract = touchCast = touchDash = touchShield = touchMenu = false;
        }

        public static Vector2 Move()
        {
            Vector2 v = TouchMove;
#if ENABLE_INPUT_SYSTEM && NEXO_INPUT_SYSTEM
            var k = Keyboard.current;
            if (k != null)
            {
                if (k.wKey.isPressed || k.upArrowKey.isPressed) v.y += 1;
                if (k.sKey.isPressed || k.downArrowKey.isPressed) v.y -= 1;
                if (k.dKey.isPressed || k.rightArrowKey.isPressed) v.x += 1;
                if (k.aKey.isPressed || k.leftArrowKey.isPressed) v.x -= 1;
            }
            if (Gamepad.current != null) v += Gamepad.current.leftStick.ReadValue();
#else
            v += new Vector2(Input.GetAxisRaw("Horizontal"), Input.GetAxisRaw("Vertical"));
#endif
            return Vector2.ClampMagnitude(v, 1);
        }

        public static Vector2 Look()
        {
#if ENABLE_INPUT_SYSTEM && NEXO_INPUT_SYSTEM
            Vector2 v = Vector2.zero;
            if (Mouse.current != null && Mouse.current.rightButton.isPressed) v += Mouse.current.delta.ReadValue() * .12f;
            if (Gamepad.current != null) v += Gamepad.current.rightStick.ReadValue() * 2.4f;
            return v;
#else
            return Input.GetMouseButton(1) ? new Vector2(Input.GetAxis("Mouse X"), Input.GetAxis("Mouse Y")) * 2.4f : Vector2.zero;
#endif
        }

        public static bool Sprint()
        {
#if ENABLE_INPUT_SYSTEM && NEXO_INPUT_SYSTEM
            return TouchSprint || (Keyboard.current != null && Keyboard.current.leftShiftKey.isPressed) || (Gamepad.current != null && Gamepad.current.leftStickButton.isPressed);
#else
            return TouchSprint || Input.GetKey(KeyCode.LeftShift);
#endif
        }

#if ENABLE_INPUT_SYSTEM && NEXO_INPUT_SYSTEM
        static bool Down(UnityEngine.InputSystem.Key key) => Keyboard.current != null && Keyboard.current[key].wasPressedThisFrame;
        static bool Pad(System.Func<Gamepad, UnityEngine.InputSystem.Controls.ButtonControl> button) => Gamepad.current != null && button(Gamepad.current).wasPressedThisFrame;
        public static bool Jump() => Consume(ref touchJump) | Down(UnityEngine.InputSystem.Key.Space) | Pad(g => g.buttonSouth);
        public static bool Interact() => Consume(ref touchInteract) | Down(UnityEngine.InputSystem.Key.E) | Pad(g => g.buttonEast);
        public static bool Cast() => Consume(ref touchCast) | Down(UnityEngine.InputSystem.Key.Q) | Pad(g => g.buttonWest);
        public static bool Dash() => Consume(ref touchDash) | Down(UnityEngine.InputSystem.Key.Digit1) | Pad(g => g.rightShoulder);
        public static bool Shield() => Consume(ref touchShield) | Down(UnityEngine.InputSystem.Key.Digit2) | Pad(g => g.leftShoulder);
        public static bool Menu() => Consume(ref touchMenu) | Down(UnityEngine.InputSystem.Key.Escape) | Pad(g => g.startButton);
#else
        public static bool Jump() => Consume(ref touchJump) | Input.GetKeyDown(KeyCode.Space);
        public static bool Interact() => Consume(ref touchInteract) | Input.GetKeyDown(KeyCode.E);
        public static bool Cast() => Consume(ref touchCast) | Input.GetKeyDown(KeyCode.Q);
        public static bool Dash() => Consume(ref touchDash) | Input.GetKeyDown(KeyCode.Alpha1);
        public static bool Shield() => Consume(ref touchShield) | Input.GetKeyDown(KeyCode.Alpha2);
        public static bool Menu() => Consume(ref touchMenu) | Input.GetKeyDown(KeyCode.Escape);
#endif
    }
}
