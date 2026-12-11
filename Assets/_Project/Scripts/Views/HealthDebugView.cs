using ArenaSurvival.HealthSystem;
using UnityEngine;

namespace ArenaSurvival.Views
{
    /// <summary>
    /// Визуальное представление здоровья, подписывается на события Health.
    /// </summary>
    public sealed class HealthDebugView : MonoBehaviour
    {
        [Header("References")]
        [SerializeField]
        private Health health;

        private void Awake()
        {
        }

        private void OnEnable()
        {
            if (health == null)
            {
                return;
            }

            health.HealthChanged += HandleHealthChanged;

            health.Died += HandleDied;
        }

        private void Start()
        {
        }

        private void OnDisable()
        {
            if (health == null)
            {
                return;
            }

            health.HealthChanged -= HandleHealthChanged;

            health.Died -= HandleDied;
        }

        private void HandleHealthChanged(int current, int maximum)
        {
            // Здесь у тебя в лекции, скорее всего, Debug.Log
            Debug.Log($"[HealthDebugView] HP: {current}/{maximum}", this);
        }

        private void HandleDied()
        {
            // И здесь тоже
            Debug.Log("[HealthDebugView] Объект погиб.", this);
        }
    }
}