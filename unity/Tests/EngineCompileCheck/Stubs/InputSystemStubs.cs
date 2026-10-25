// Compile-check stubs: only the Input System members the NEXO runtime reads (com.unity.inputsystem 1.x).
using UnityEngine;
namespace UnityEngine.InputSystem.Controls
{
    public class ButtonControl { public bool isPressed => false; public bool wasPressedThisFrame => false; }
    public class Vector2Control { public Vector2 ReadValue() => Vector2.zero; }
    public class KeyControl : ButtonControl { }
}
namespace UnityEngine.InputSystem
{
    using UnityEngine.InputSystem.Controls;
    public enum Key { Space, E, Q, Digit1, Digit2, Escape }
    public class Keyboard
    {
        public static Keyboard current => null;
        public KeyControl this[Key key] => null;
        public KeyControl wKey, aKey, sKey, dKey, upArrowKey, downArrowKey, leftArrowKey, rightArrowKey, leftShiftKey;
    }
    public class Mouse { public static Mouse current => null; public ButtonControl rightButton; public Vector2Control delta; }
    public class Gamepad
    {
        public static Gamepad current => null;
        public Vector2Control leftStick, rightStick;
        public ButtonControl buttonSouth, buttonEast, buttonWest, rightShoulder, leftShoulder, startButton, leftStickButton;
    }
}
