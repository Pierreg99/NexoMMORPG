using UnityEngine;

namespace Nexo.Unity
{
    /// <summary>Campaign guardian, Endworld boss or wild patrol. Guardians chase within 7 m and return home beyond
    /// 16 m; patrols wander, leash at 14 m and respawn. Mirrors the Godot and Unreal enemy rules.</summary>
    public sealed class NexoCreature : MonoBehaviour
    {
        public bool Boss, Patrol;
        public int Anchor = -1, Level = 1;
        public string Label = "Ankerwächter";
        public float Health = 70, MaxHealth = 70, Damage = 12, Aggro = 7, Leash = 16, Wander = 3.5f, RespawnSeconds = 45;
        public Vector3 Home;
        public GameObject Model;
        public bool Alive => Health > 0;
        CharacterController body;
        float attackAt, rootUntil, wanderAt, respawnAt, fall;
        Vector3 target;
        bool dead;
        string clip = "";

        void Awake()
        {
            body = gameObject.AddComponent<CharacterController>();
            body.height = 1.6f; body.radius = .36f; body.center = new Vector3(0, .8f, 0);
        }

        public void Configure(float height, float radius)
        {
            body.height = height; body.radius = radius; body.center = new Vector3(0, height * .5f, 0);
        }

        void Play(string name, bool loop = true)
        {
            if (clip == name) return;
            if (NexoAssets.Play(Model, name, loop)) clip = name;
        }

        /// <summary>Sets health to zero for persisted defeats without awarding anything again.</summary>
        public void MarkDefeated()
        {
            Health = 0;
            dead = true;
            body.enabled = false;
            Play("Death", false);
        }

        public void Hit(float damage, float rootSeconds, float now)
        {
            if (!Alive) return;
            Health = Mathf.Max(0, Health - damage);
            rootUntil = Mathf.Max(rootUntil, now + rootSeconds);
            clip = "";
            Play(Health > 0 ? "Hit" : "Death", false);
        }

        public void Tick(float dt, float now, NexoPlayer player, float wanderRoll)
        {
            if (!Alive)
            {
                if (!dead)
                {
                    dead = true;
                    body.enabled = false;
                    respawnAt = now + RespawnSeconds;
                    Play("Death", false);
                }
                else if (Patrol && now >= respawnAt)
                {
                    // Wild patrols return after their timer; campaign guardians never do.
                    dead = false;
                    Health = MaxHealth;
                    transform.position = Home;
                    body.enabled = true;
                    clip = "";
                    Play("Idle");
                }
                return;
            }
            Vector3 position = transform.position;
            float distance = player != null ? Vector3.Distance(position, player.transform.position) : float.MaxValue;
            float fromHome = Vector2.Distance(new Vector2(position.x, position.z), new Vector2(Home.x, Home.z));
            bool chase = player != null && player.Health > 0 && distance < Aggro && (!Patrol || fromHome < Leash);
            if (Patrol && !chase && now >= wanderAt)
            {
                float angle = wanderRoll * Mathf.PI * 2, radius = Mathf.Repeat(wanderRoll * 7.31f, 1) * Wander;
                target = Home + new Vector3(Mathf.Cos(angle) * radius, 0, Mathf.Sin(angle) * radius);
                wanderAt = now + 3 + Mathf.Repeat(wanderRoll * 3.7f, 1) * 3;
            }
            Vector3 destination = chase ? player.transform.position : Patrol ? target : Home;
            if (fromHome > Leash) destination = Home;
            Vector3 move = destination - position;
            move.y = 0;
            bool moving = move.magnitude > (chase ? 1.5f : .4f) && now >= rootUntil;
            float speed = Patrol ? (chase ? 2.6f : 1.1f) : 2.2f;
            fall = body.isGrounded ? -1 : fall - 18 * dt;
            Vector3 velocity = moving ? move.normalized * speed : Vector3.zero;
            velocity.y = fall;
            body.Move(velocity * dt);
            if (moving) transform.rotation = Quaternion.LookRotation(new Vector3(move.x, 0, move.z));
            if (chase && distance < 1.9f && now >= attackAt)
            {
                attackAt = now + (Boss ? 1.1f : Patrol ? 1.4f : 1.6f);
                clip = "";
                Play("Attack_A", false);
                player.TakeDamage(Damage, now);
            }
            else if (now > attackAt - 1) Play(moving ? (chase && Patrol ? "Run" : "Walk") : "Idle");
        }
    }
}
