<template>
  <div class="restocking">
    <div class="page-header">
      <h2>{{ t('restocking.title') }}</h2>
      <p>{{ t('restocking.description') }}</p>
    </div>

    <div v-if="loading" class="loading">{{ t('common.loading') }}</div>
    <div v-else-if="error" class="error">{{ error }}</div>
    <div v-else>
      <!-- Budget Slider Card -->
      <div class="card budget-card">
        <div class="card-header">
          <span class="card-title">{{ t('restocking.budget') }}</span>
          <span class="budget-display">${{ formatCurrency(budget) }}</span>
        </div>
        <div class="budget-slider-section">
          <input
            v-model.number="budget"
            type="range"
            min="0"
            max="100000"
            step="1000"
            class="budget-slider"
          />
          <div class="budget-info-chips">
            <div class="chip">
              <span class="chip-label">{{ t('restocking.totalCost') }}</span>
              <span class="chip-value">${{ formatCurrency(totalCost) }}</span>
            </div>
            <div class="chip">
              <span class="chip-label">{{ t('restocking.itemCount') }}</span>
              <span class="chip-value">{{ itemCount }} {{ t('common.items') }}</span>
            </div>
            <div class="chip" :class="{ 'chip-warning': remainingBudget < 0, 'chip-success': remainingBudget >= 0 }">
              <span class="chip-label">Remaining</span>
              <span class="chip-value">${{ formatCurrency(remainingBudget) }}</span>
            </div>
          </div>
        </div>
      </div>

      <!-- Recommendations Table -->
      <div class="card">
        <div class="card-header">
          <span class="card-title">{{ t('restocking.recommendedItems') }}</span>
          <button
            @click="placeOrder"
            :disabled="suggestions.length === 0 || orderSubmitting"
            class="btn-primary"
          >
            {{ orderSubmitting ? 'Submitting...' : t('restocking.placeOrder') }}
          </button>
        </div>

        <div v-if="orderPlaced" class="success-message">
          ✓ {{ t('restocking.orderPlaced') }}
        </div>

        <div v-if="suggestions.length === 0" class="empty-state">
          {{ t('restocking.noSuggestions') }}
        </div>

        <div v-else class="table-container">
          <table class="restocking-table">
            <thead>
              <tr>
                <th class="col-sku">{{ t('restocking.table.sku') }}</th>
                <th class="col-item">{{ t('restocking.table.itemName') }}</th>
                <th class="col-category">{{ t('restocking.table.category') }}</th>
                <th class="col-cost">{{ t('restocking.table.unitCost') }}</th>
                <th class="col-qty">{{ t('restocking.table.quantity') }}</th>
                <th class="col-subtotal">{{ t('restocking.table.subtotal') }}</th>
                <th class="col-lead">{{ t('restocking.table.leadTime') }}</th>
                <th class="col-delivery">{{ t('restocking.table.estDelivery') }}</th>
                <th class="col-trend">{{ t('restocking.table.trend') }}</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="item in suggestions" :key="item.sku">
                <td class="col-sku">{{ item.sku }}</td>
                <td class="col-item">{{ item.item_name }}</td>
                <td class="col-category">{{ item.category }}</td>
                <td class="col-cost">${{ item.unit_cost.toFixed(2) }}</td>
                <td class="col-qty">{{ item.recommended_qty }}</td>
                <td class="col-subtotal">${{ item.subtotal.toFixed(2) }}</td>
                <td class="col-lead">{{ item.lead_time_days }} days</td>
                <td class="col-delivery">{{ item.estimated_delivery }}</td>
                <td class="col-trend">
                  <span :class="['badge', item.trend]">{{ item.trend }}</span>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>
  </div>
</template>

<script>
import { ref, computed, watch, onMounted } from 'vue'
import { api } from '../api'
import { useI18n } from '../composables/useI18n'

export default {
  name: 'Restocking',
  setup() {
    const { t } = useI18n()
    const budget = ref(50000)
    const suggestions = ref([])
    const loading = ref(false)
    const error = ref(null)
    const orderSubmitting = ref(false)
    const orderPlaced = ref(false)

    // Computed properties
    const totalCost = computed(() => {
      return suggestions.value.reduce((sum, item) => sum + item.subtotal, 0)
    })

    const itemCount = computed(() => suggestions.value.length)

    const remainingBudget = computed(() => budget.value - totalCost.value)

    // Format number as currency string without symbol
    const formatCurrency = (value) => {
      return value.toLocaleString('en-US', { minimumFractionDigits: 0, maximumFractionDigits: 0 })
    }

    // Load suggestions with debounce (300ms)
    let debounceTimer
    const loadSuggestions = async () => {
      clearTimeout(debounceTimer)
      loading.value = true
      error.value = null

      debounceTimer = setTimeout(async () => {
        try {
          suggestions.value = await api.getRestockingSuggestions(budget.value)
          orderPlaced.value = false
        } catch (err) {
          error.value = 'Failed to load suggestions'
          console.error('Suggestions error:', err)
        } finally {
          loading.value = false
        }
      }, 300)
    }

    // Place order
    const placeOrder = async () => {
      orderSubmitting.value = true
      try {
        await api.createRestockingOrder({
          budget: budget.value,
          items: suggestions.value,
          total_cost: totalCost.value
        })
        orderPlaced.value = true
        // Reset after success
        setTimeout(() => {
          budget.value = 50000
        }, 2000)
      } catch (err) {
        error.value = 'Failed to place order'
        console.error('Order error:', err)
      } finally {
        orderSubmitting.value = false
      }
    }

    // Watch budget for changes
    watch(budget, loadSuggestions, { immediate: true })

    return {
      t,
      budget,
      suggestions,
      loading,
      error,
      orderSubmitting,
      orderPlaced,
      totalCost,
      itemCount,
      remainingBudget,
      formatCurrency,
      placeOrder
    }
  }
}
</script>

<style scoped>
.restocking {
  width: 100%;
}

.budget-card {
  margin-bottom: 2rem;
}

.budget-display {
  font-size: 1.5rem;
  font-weight: 700;
  color: #667eea;
  margin-left: auto;
}

.budget-slider-section {
  padding: 1.5rem;
  background: #f8f9fa;
  border-radius: 8px;
}

.budget-slider {
  width: 100%;
  height: 8px;
  border-radius: 4px;
  background: #e2e8f0;
  outline: none;
  -webkit-appearance: none;
  margin-bottom: 1.5rem;
}

.budget-slider::-webkit-slider-thumb {
  -webkit-appearance: none;
  appearance: none;
  width: 24px;
  height: 24px;
  border-radius: 50%;
  background: #667eea;
  cursor: pointer;
  box-shadow: 0 2px 4px rgba(102, 126, 234, 0.4);
}

.budget-slider::-moz-range-thumb {
  width: 24px;
  height: 24px;
  border-radius: 50%;
  background: #667eea;
  cursor: pointer;
  border: none;
  box-shadow: 0 2px 4px rgba(102, 126, 234, 0.4);
}

.budget-info-chips {
  display: flex;
  gap: 1rem;
  flex-wrap: wrap;
}

.chip {
  background: white;
  border: 1px solid #e2e8f0;
  border-radius: 6px;
  padding: 0.75rem 1rem;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 0.25rem;
  flex: 1;
  min-width: 130px;
}

.chip-label {
  font-size: 0.75rem;
  color: #64748b;
  font-weight: 600;
  text-transform: uppercase;
  letter-spacing: 0.5px;
}

.chip-value {
  font-size: 1.25rem;
  font-weight: 700;
  color: #0f172a;
}

.chip-warning .chip-value {
  color: #dc2626;
}

.chip-success .chip-value {
  color: #059669;
}

.btn-primary {
  background: #667eea;
  color: white;
  border: none;
  padding: 0.75rem 1.5rem;
  border-radius: 6px;
  font-weight: 600;
  cursor: pointer;
  transition: all 0.2s ease;
  margin-left: auto;
}

.btn-primary:hover:not(:disabled) {
  background: #5568d3;
  box-shadow: 0 4px 12px rgba(102, 126, 234, 0.3);
}

.btn-primary:disabled {
  background: #cbd5e1;
  cursor: not-allowed;
  opacity: 0.6;
}

.success-message {
  background: #d1fae5;
  border-left: 4px solid #059669;
  color: #065f46;
  padding: 1rem;
  border-radius: 6px;
  margin-bottom: 1rem;
  font-weight: 600;
}

.empty-state {
  text-align: center;
  padding: 2rem;
  color: #64748b;
  font-size: 0.938rem;
}

.restocking-table {
  width: 100%;
  border-collapse: collapse;
}

.restocking-table thead {
  background: #f8fafc;
  border-top: 1px solid #e2e8f0;
  border-bottom: 1px solid #e2e8f0;
}

.restocking-table th {
  text-align: left;
  padding: 0.5rem 0.75rem;
  font-weight: 600;
  color: #475569;
  font-size: 0.75rem;
  text-transform: uppercase;
  letter-spacing: 0.05em;
}

.restocking-table td {
  padding: 0.5rem 0.75rem;
  border-top: 1px solid #f1f5f9;
  color: #334155;
  font-size: 0.875rem;
}

.restocking-table tbody tr:hover {
  background: #f8fafc;
}

.col-sku { width: 80px; }
.col-item { width: 150px; }
.col-category { width: 100px; }
.col-cost { width: 80px; }
.col-qty { width: 60px; }
.col-subtotal { width: 90px; }
.col-lead { width: 90px; }
.col-delivery { width: 100px; }
.col-trend { width: 90px; }
</style>
