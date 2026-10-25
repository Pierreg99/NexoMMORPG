using Nexo.Core;
using UnityEngine;

namespace Nexo.Unity
{
    /// <summary>Third-person traveler: CharacterController movement inside the 24 m walking radius, jump, sprint,
    /// phase-step dash, shield and an orbiting camera that avoids terrain.</summary>
    public sealed class NexoPlayer : MonoBehaviour
    {
        public float Health = 100;
        public float ShieldUntil, DashUntil;
        public GameObject Model;
        public Transform CameraPivot;
        public Camera View;
        public NexoGame Game;
        CharacterController body;
        Vector3 velocity;
        float yaw = 90, pitch = 10;
        string clip = "";

        void Awake()
        {
            body = gameObject.AddComponent<CharacterController>();
            body.height = 1.8f; body.radius = .34f; body.center = new Vector3(0, .9f, 0); body.stepOffset = .4f;
            CameraPivot = new GameObject("CameraPivot").transform;
            View = new GameObject("Camera").AddComponent<Camera>();
            View.tag = "MainCamera";
            View.fieldOfView = 62;
            View.nearClipPlane = .1f; View.farClipPlane = 500;
            View.gameObject.AddComponent<AudioListener>();
            View.transform.SetParent(CameraPivot, false);
        }

        public void Teleport(Vector3 position)
        {
            body.enabled = false;
            transform.position = position;
            body.enabled = true;
            velocity = Vector3.zero;
        }

        public void TakeDamage(float amount, float now)
        {
            Health = (float)NexoRules.DamagedHealth(Health, amount, now < ShieldUntil, Game != null ? Game.Campaign.MaxHealth : 100);
            if (Health <= 0 && Game != null) Game.PlayerDefeated();
        }

        public void Dash(float now)
        {
            velocity = transform.forward * 16 + Vector3.up;
            DashUntil = now + .18f;
        }

        void Play(string name)
        {
            if (clip == name) return;
            if (NexoAssets.Play(Model, name)) clip = name;
        }

        public void Tick(float dt, float now, bool locked)
        {
            Vector2 look = locked ? Vector2.zero : NexoInput.Look();
            yaw += look.x; pitch = Mathf.Clamp(pitch - look.y, -10, 55);
            Vector2 input = locked || Health <= 0 ? Vector2.zero : NexoInput.Move();
            bool sprint = NexoInput.Sprint();
            var forward = Quaternion.Euler(0, yaw, 0) * Vector3.forward;
            var right = Quaternion.Euler(0, yaw, 0) * Vector3.right;
            Vector3 move = (forward * input.y + right * input.x);
            if (now >= DashUntil)
            {
                float speed = sprint ? 7f : 4.2f;
                velocity.x = move.x * speed;
                velocity.z = move.z * speed;
            }
            if (body.isGrounded && velocity.y < 0) velocity.y = -1;
            else velocity.y -= 18 * dt;
            if (!locked && body.isGrounded && NexoInput.Jump()) velocity.y = 6;
            body.Move(velocity * dt);
            Vector3 p = transform.position;
            var planar = new Vector2(p.x, p.z);
            if (planar.magnitude > NexoRules.WalkRadius)
            {
                planar = planar.normalized * (float)NexoRules.WalkRadius;
                Teleport(new Vector3(planar.x, p.y, planar.y));
            }
            float ground = (float)NexoRules.Height(Game.World.Biome, transform.position.x, transform.position.z);
            if (transform.position.y < ground - 2) Teleport(new Vector3(transform.position.x, ground + .2f, transform.position.z));
            if (move.sqrMagnitude > .01f) transform.rotation = Quaternion.Slerp(transform.rotation, Quaternion.LookRotation(move), Mathf.Min(1, dt * 12));
            Play(move.sqrMagnitude > .01f ? (sprint ? "Run" : "Walk") : "Idle");
            // Orbit camera with a terrain-aware arm length.
            CameraPivot.position = transform.position + Vector3.up * 1.5f;
            CameraPivot.rotation = Quaternion.Euler(pitch, yaw, 0);
            float arm = 5.4f;
            if (Physics.Raycast(CameraPivot.position, -CameraPivot.forward, out RaycastHit hit, arm, 1 << 0, QueryTriggerInteraction.Ignore) && hit.collider.gameObject.name == "Terrain")
                arm = Mathf.Max(.8f, hit.distance - .2f);
            View.transform.localPosition = new Vector3(0, 0, -arm);
        }
    }
}
