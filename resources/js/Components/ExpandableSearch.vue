<template>
  <div
    ref="wrapperRef"
    class="expandable-search"
    :class="{ 'is-expanded': isExpanded || Boolean(modelValue) }"
  >
    <button
      type="button"
      class="expandable-search-trigger"
      @click="openSearch"
      :title="title || placeholder"
      :aria-label="title || placeholder"
    >
      <i class="material-symbols-rounded expandable-search-icon">search</i>
    </button>
    <input
      ref="inputRef"
      :value="modelValue"
      type="text"
      class="expandable-search-input"
      :placeholder="placeholder"
      @focus="isExpanded = true"
      @blur="handleBlur"
      @input="handleInput"
      @keyup.enter="emit('enter')"
      @keydown.esc="clearAndClose"
    />
    <button
      v-if="isExpanded || Boolean(modelValue)"
      type="button"
      class="expandable-search-clear"
      @mousedown.prevent
      @click="clearAndClose"
      title="Clear search"
      aria-label="Clear search"
    >
      <i class="material-symbols-rounded">close</i>
    </button>
  </div>
</template>

<script setup>
import { ref, nextTick, onMounted, onUnmounted } from 'vue'

const props = defineProps({
  modelValue: {
    type: String,
    default: '',
  },
  placeholder: {
    type: String,
    default: 'Search...',
  },
  title: {
    type: String,
    default: '',
  },
})

const emit = defineEmits(['update:modelValue', 'input', 'clear', 'enter'])

const isExpanded = ref(false)
const wrapperRef = ref(null)
const inputRef = ref(null)

const openSearch = () => {
  isExpanded.value = true
  nextTick(() => {
    inputRef.value?.focus()
  })
}

const handleInput = (event) => {
  const val = event.target.value
  emit('update:modelValue', val)
  emit('input', val)
}

const clearAndClose = () => {
  emit('update:modelValue', '')
  emit('input', '')
  emit('clear')
  isExpanded.value = false
  inputRef.value?.blur()
}

const handleBlur = () => {
  if (!props.modelValue) {
    isExpanded.value = false
  }
}

const handleClickOutside = (event) => {
  if (wrapperRef.value && !wrapperRef.value.contains(event.target) && !props.modelValue) {
    isExpanded.value = false
  }
}

onMounted(() => {
  document.addEventListener('click', handleClickOutside)
})

onUnmounted(() => {
  document.removeEventListener('click', handleClickOutside)
})

defineExpose({
  focus: openSearch,
  close: clearAndClose,
})
</script>
