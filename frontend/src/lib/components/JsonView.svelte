<script>
  // Recursive, devtools-console-style JSON tree: top level expanded, everything nested starts
  // collapsed with a one-line preview, click the arrow to expand. Self-imported for recursion.
  import JsonView from './JsonView.svelte'

  let { value, keyName = null, depth = 0 } = $props()

  const isArr = $derived(Array.isArray(value))
  const isObj = $derived(value !== null && typeof value === 'object' && !isArr)
  const isContainer = $derived(isArr || isObj)
  const entries = $derived(isArr ? value.map((v, i) => [i, v]) : isObj ? Object.entries(value) : [])

  let expanded = $state(depth === 0)

  function preview(v, max = 3) {
    if (v === null || v === undefined) return 'null'
    if (Array.isArray(v)) {
      if (v.length === 0) return '[]'
      return `[${preview(v[0], 3)}${v.length > 1 ? ', …' : ''}]`
    }
    if (typeof v === 'object') {
      const keys = Object.keys(v)
      if (keys.length === 0) return '{}'
      const shown = keys.slice(0, max).map((k) => `${k}: ${preview(v[k], 1)}`)
      return `{${shown.join(', ')}${keys.length > max ? ', …' : ''}}`
    }
    if (typeof v === 'string') return `"${v.length > 40 ? v.slice(0, 40) + '…' : v}"`
    return String(v)
  }
</script>

{#if isContainer}
  <div class="jv">
    <button class="jv-head" onclick={() => (expanded = !expanded)} aria-expanded={expanded}>
      <span class="jv-arrow" class:open={expanded}>▸</span>
      {#if keyName !== null}<span class="jv-key">{keyName}</span><span class="jv-colon">:</span>{/if}
      {#if expanded}
        <span class="jv-bracket">{isArr ? '[' : '{'}</span>
      {:else}
        <span class="jv-preview">{preview(value)}</span>
      {/if}
    </button>
    {#if expanded}
      <div class="jv-children">
        {#each entries as [k, v] (k)}
          <JsonView value={v} keyName={k} depth={depth + 1} />
        {/each}
      </div>
      <div class="jv-bracket jv-close">{isArr ? ']' : '}'}</div>
    {/if}
  </div>
{:else}
  <div class="jv-leaf">
    {#if keyName !== null}<span class="jv-key">{keyName}</span><span class="jv-colon">:</span>{/if}
    {#if typeof value === 'string'}<span class="jv-string">"{value}"</span>
    {:else if typeof value === 'number'}<span class="jv-number">{value}</span>
    {:else if typeof value === 'boolean'}<span class="jv-bool">{String(value)}</span>
    {:else}<span class="jv-null">null</span>{/if}
  </div>
{/if}

<style>
  .jv, .jv-leaf { font-family: ui-monospace, Menlo, monospace; font-size: 0.7rem; line-height: 1.55; }
  .jv-head {
    background: none; border: none; cursor: pointer; font: inherit; padding: 0; margin: 0;
    display: inline-flex; align-items: baseline; gap: 0.25rem; color: inherit; text-align: left;
  }
  .jv-arrow { display: inline-block; color: #94a3b8; transition: transform 0.1s; font-size: 0.62rem; }
  .jv-arrow.open { transform: rotate(90deg); }
  .jv-children { padding-left: 1.1rem; border-left: 1px solid rgba(255, 255, 255, 0.08); margin-left: 0.2rem; }
  .jv-close { padding-left: 0; }
  .jv-key { color: #7dd3fc; }
  .jv-colon { color: #64748b; margin-right: 0.3rem; }
  .jv-bracket { color: #94a3b8; }
  .jv-preview { color: #64748b; }
  .jv-string { color: #fca5a5; }
  .jv-number { color: #93c5fd; }
  .jv-bool, .jv-null { color: #c4b5fd; }
  .jv-leaf { padding-left: 0; }
</style>
