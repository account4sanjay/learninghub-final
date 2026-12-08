<script>
  import { onDestroy } from 'svelte'
  import { api } from '../api.js'
  import Icon from '../components/Icon.svelte'

  // Phase 3 Gatling stress test, run on demand against the already-running stack. The actual run
  // happens on the HOST (via ops-runner.py -> stress-test.sh), not in a container — this page just
  // starts it, polls status, and once done shows the generated report inline.
  let form = $state({ users: 50, rampSeconds: 20, durationSeconds: 60 })
  let status = $state(null) // { state: 'idle'|'running'|'done'|'failed', startedAt, runDir, error, assertionsFailed }
  let error = $state('')
  let elapsed = $state(0)

  let statusTimer = null
  let tickTimer = null

  const expectedSeconds = $derived(form.rampSeconds + form.durationSeconds + 45) // +45s build/report overhead
  const progressPct = $derived.by(() => {
    if (status?.state === 'done' || status?.state === 'failed') return 100
    if (status?.state !== 'running' || !status.startedAt) return 0
    return Math.min(99, Math.round((elapsed / expectedSeconds) * 100))
  })
  const running = $derived(status?.state === 'running')

  function stopTimers() {
    if (statusTimer) clearInterval(statusTimer)
    if (tickTimer) clearInterval(tickTimer)
    statusTimer = null
    tickTimer = null
  }

  async function pollOnce() {
    try {
      status = await api.get('/api/ops/stress-test/status')
      if (status.state !== 'running') stopTimers()
    } catch (e) {
      error = e.message
      stopTimers()
    }
  }

  function startPolling() {
    stopTimers()
    statusTimer = setInterval(pollOnce, 2000)
    tickTimer = setInterval(() => {
      if (status?.startedAt) elapsed = Date.now() / 1000 - status.startedAt
    }, 500)
  }

  async function runTest() {
    error = ''
    try {
      status = await api.post('/api/ops/stress-test/start', {
        users: form.users, rampSeconds: form.rampSeconds, durationSeconds: form.durationSeconds,
      })
      elapsed = 0
      startPolling()
    } catch (e) {
      error = e.message
    }
  }

  // resume polling if a run was already in progress (e.g. the admin navigated away and back)
  pollOnce().then(() => { if (status?.state === 'running') startPolling() })

  onDestroy(stopTimers)
</script>

<div class="page">
  <h1 class="page-title">Gatling - Stress Test</h1>
  <p class="page-sub">Load-test the running stack (Phase 3). Runs on the host against the live gateway; the report below is the real Gatling output.</p>

  {#if error}<div class="banner err">{error}</div>{/if}

  <div class="card form-card">
    <h3>Test parameters</h3>
    <div class="fields">
      <label>Users <input type="number" min="1" max="500" bind:value={form.users} disabled={running} /></label>
      <label>Ramp-up (seconds) <input type="number" min="1" max="600" bind:value={form.rampSeconds} disabled={running} /></label>
      <label>Duration (seconds) <input type="number" min="1" max="1800" bind:value={form.durationSeconds} disabled={running} /></label>
    </div>
    <button class="btn btn-primary run-btn" onclick={runTest} disabled={running}>
      <Icon name="flask" size={14} /> {running ? 'Running…' : 'Run Stress Test'}
    </button>

    {#if status?.state === 'running' || status?.state === 'done' || status?.state === 'failed'}
      <div class="progress-wrap">
        <div class="track"><div class="fill" class:fail={status.state === 'failed'} style="width:{progressPct}%"></div></div>
        <span class="pct">
          {#if status.state === 'running'}Running… ~{Math.max(0, Math.round(expectedSeconds - elapsed))}s remaining
          {:else if status.state === 'done'}Done{status.assertionsFailed ? ' — assertion(s) not met' : ''}
          {:else}Failed
          {/if}
        </span>
      </div>
      {#if status.state === 'failed' && status.error}<p class="fail-msg">{status.error}</p>{/if}
    {/if}
  </div>

  {#if status?.state === 'done' && status.runDir}
    {#if status.assertionsFailed}
      <div class="banner warn">
        The test ran and completed, but one or more of Gatling's own pass/fail assertions weren't
        met (e.g. a response-time threshold) — see the report below for which one and by how much.
      </div>
    {/if}
    <div class="card report-card">
      <h3>Report</h3>
      <iframe class="report-frame" src="/api/ops/stress-test/report/?run={status.runDir}" title="Gatling stress test report"></iframe>
    </div>
  {/if}
</div>

<style>
  .page-sub { color: var(--text-2); font-size: 0.86rem; margin-top: 0.3rem; margin-bottom: 1.1rem; }
  .banner { padding: 0.6rem 0.9rem; border-radius: 10px; font-size: 0.85rem; margin-bottom: 0.8rem; }
  .banner.err { background: var(--t-red); color: #991b1b; }
  .banner.warn { background: #fef3c7; color: #92400e; }

  .form-card { padding: 1.1rem 1.2rem; margin-bottom: 1rem; }
  .form-card h3 { font-size: 0.95rem; margin-bottom: 0.8rem; }
  .fields { display: grid; grid-template-columns: repeat(3, 1fr); gap: 0.9rem; margin-bottom: 1rem; }
  .fields label { display: flex; flex-direction: column; gap: 0.3rem; font-size: 0.78rem; font-weight: 600; color: var(--text-2); }
  .fields input { border: 1px solid var(--border); border-radius: 9px; padding: 0.5rem 0.7rem; font: inherit; font-size: 0.86rem; color: var(--text); width: 100%; }
  .fields input:focus { outline: none; border-color: var(--primary); }
  .fields input:disabled { background: var(--bg); color: var(--text-3); }
  .run-btn { display: inline-flex; align-items: center; gap: 0.4rem; }

  .progress-wrap { margin-top: 1.1rem; display: flex; align-items: center; gap: 0.8rem; }
  .track { flex: 1; height: 8px; background: #eef1f6; border-radius: 4px; overflow: hidden; }
  .fill { height: 100%; background: var(--primary); border-radius: 4px; transition: width 0.4s linear; }
  .fill.fail { background: var(--c-red); }
  .pct { font-size: 0.8rem; color: var(--text-2); white-space: nowrap; }
  .fail-msg { color: #991b1b; font-size: 0.82rem; margin-top: 0.6rem; }

  .report-card { padding: 1.1rem 1.2rem; }
  .report-card h3 { font-size: 0.95rem; margin-bottom: 0.8rem; }
  .report-frame { width: 100%; height: 80vh; border: 1px solid var(--border); border-radius: 9px; }

  /* the Gatling report itself needs real width for its charts/stats table (truncates well
     past the app's normal 1240px reading-width page cap) — let this page use the full content area.
     Plain (non-:global) on purpose: Svelte scopes this to only this component's own .page element. */
  .page { max-width: none; }

  @media (max-width: 700px) { .fields { grid-template-columns: 1fr; } }
</style>
