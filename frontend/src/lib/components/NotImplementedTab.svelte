<script>
  import { fly, slide } from 'svelte/transition'

  // App-wide, static inventory of every designed endpoint (64, per the Phase 1 design) — cross-checked
  // against each service's own NotImplementedFilter.IMPLEMENTED set / ImplementedByFilter (the actual
  // source of truth each backend enforces), not just whatever API calls happen to fire on the current
  // page. Unlike Shell's per-route "Not Implemented" banner (which only shows what the current page
  // just called and resets on navigation), this stays constant across the whole app until updated.
  //
  // To keep this in sync: when an endpoint is implemented for every role, flip its `implemented` flag
  // to true and drop its `note` here, and move it in the matching service's NotImplementedFilter too.
  // When every endpoint for a service is done, replace that service's NotImplementedFilter with an
  // ImplementedByFilter (see schedule-service/payment-service/user-service for the pattern).
  function eps(...lines) {
    return lines.map((l) => {
      const [method, ...rest] = l.split(' ')
      return { method, path: rest.join(' '), implemented: true }
    })
  }

  const SERVICES = [
    { owner: 'Victoria Achom', service: 'schedule-service', endpoints: eps(
      'GET /api/schedule/month', 'GET /api/schedule/sessions',
      'PUT /api/schedule/sessions/by-course/{courseId}', 'DELETE /api/schedule/sessions/by-course/{courseId}',
      'GET /api/schedule/term', 'GET /api/schedule/terms', 'GET /api/schedule/today', 'GET /api/schedule/week',
    ) },
    { owner: 'Victoria Achom', service: 'payment-service', endpoints: eps(
      'GET /api/payments/billing', 'GET /api/payments/history', 'GET /api/payments/invoices/{id}/details',
      'GET /api/payments/methods', 'POST /api/payments/pay', 'GET /api/payments/summary', 'GET /api/payments/upcoming',
    ) },
    { owner: 'David Coulter', service: 'user-service', endpoints: eps(
      'GET /api/users/admin/users', 'POST /api/users/admin/users', 'PUT /api/users/admin/users/{id}',
      'DELETE /api/users/admin/users/{id}', 'POST /api/users/admin/users/{id}/activate',
      'POST /api/users/admin/users/{id}/avatar', 'POST /api/users/admin/users/{id}/suspend',
      'GET /api/users/avatar/{username}', 'GET /api/users/directory', 'GET /api/users/me',
      'GET /api/users/profile', 'PUT /api/users/profile', 'PUT /api/users/profile/avatar', 'GET /api/users/teachers',
    ) },
    { owner: 'Renae Nicole Weiss', service: 'enrollment-service', endpoints: eps(
      'GET /api/enrollment/classes', 'GET /api/enrollment/courses', 'DELETE /api/enrollment/drop/{courseId}',
      'POST /api/enrollment/enroll/{courseId}', 'GET /api/enrollment/grade-levels', 'GET /api/enrollment/my-classes',
      'GET /api/enrollment/roster', 'GET /api/enrollment/state', 'GET /api/enrollment/subjects',
      'POST /api/enrollment/subjects', 'PUT /api/enrollment/subjects/{id}', 'DELETE /api/enrollment/subjects/{id}',
    ) },
    { owner: 'Sanjay Chaudhuri', service: 'dashboard-service', endpoints: eps(
      'GET /api/dashboard/analytics', 'GET /api/dashboard/today',
    ) },
    { owner: 'Sai Sudha Piratla', service: 'assessment-service', endpoints: [
      { method: 'GET', path: '/api/assessment/list', implemented: false },
      { method: 'GET', path: '/api/assessment/performance', implemented: false },
      { method: 'GET', path: '/api/assessment/submissions', implemented: false },
      { method: 'GET', path: '/api/assessment/submissions/{attemptId}', implemented: false },
      { method: 'POST', path: '/api/assessment/submissions/{attemptId}/grade', implemented: false },
      { method: 'GET', path: '/api/assessment/summary', implemented: true, note: 'admin only' },
      { method: 'POST', path: '/api/assessment/teacher/assessments', implemented: false },
      { method: 'GET', path: '/api/assessment/teacher/assessments/{id}', implemented: false },
      { method: 'PUT', path: '/api/assessment/teacher/assessments/{id}', implemented: false },
      { method: 'DELETE', path: '/api/assessment/teacher/assessments/{id}', implemented: false },
      { method: 'GET', path: '/api/assessment/{id}', implemented: false },
      { method: 'PUT', path: '/api/assessment/{id}/answers', implemented: false },
      { method: 'POST', path: '/api/assessment/{id}/assignment', implemented: false },
      { method: 'GET', path: '/api/assessment/{id}/questions', implemented: false },
      { method: 'GET', path: '/api/assessment/{id}/review', implemented: false },
      { method: 'POST', path: '/api/assessment/{id}/start', implemented: false },
      { method: 'POST', path: '/api/assessment/{id}/submit', implemented: false },
    ] },
    { owner: 'Jay Bruhn Schraml', service: 'learning-service', endpoints: [
      { method: 'GET', path: '/api/learning/classes', implemented: true, note: 'admin only' },
      { method: 'GET', path: '/api/learning/overview', implemented: false },
      { method: 'PUT', path: '/api/learning/plan/items/{id}', implemented: false },
      { method: 'GET', path: '/api/learning/plan/{courseId}', implemented: false },
    ] },
  ]

  const firstName = (name) => name.split(' ')[0]

  const notImplGroups = $derived(
    SERVICES.map((s) => ({ ...s, items: s.endpoints.filter((e) => !e.implemented) })).filter((g) => g.items.length > 0),
  )
  const implGroups = $derived(
    SERVICES.map((s) => ({ ...s, items: s.endpoints.filter((e) => e.implemented) })).filter((g) => g.items.length > 0),
  )
  const notImplTotal = $derived(notImplGroups.reduce((n, g) => n + g.items.length, 0))
  const implTotal = $derived(implGroups.reduce((n, g) => n + g.items.length, 0))

  let open = $state(false)
  let activeTab = $state('not-implemented')   // 'not-implemented' | 'implemented'
  let expanded = $state(Object.fromEntries(SERVICES.map((s) => [s.service, true])))
  const visibleGroups = $derived(activeTab === 'not-implemented' ? notImplGroups : implGroups)

  function expandAll() { for (const g of visibleGroups) expanded[g.service] = true }
  function collapseAll() { for (const g of visibleGroups) expanded[g.service] = false }
</script>

{#if notImplTotal > 0}
  <button class="notch" class:open onclick={() => (open = !open)} aria-expanded={open} aria-label="API implementation status">
    <span class="chevron">{open ? '›' : '‹'}</span>
    <span class="divider"></span>
    <span class="count">{notImplTotal}</span>
    <span class="nub"></span>
  </button>

  {#if open}
    <div class="scrim" onclick={() => (open = false)}></div>
    <aside class="panel" transition:fly={{ x: 360, duration: 180 }} role="dialog" aria-label="API implementation status">
      <div class="panel-head">
        <div class="tabs">
          <button class="tab" class:active={activeTab === 'not-implemented'} onclick={() => (activeTab = 'not-implemented')}>
            Not Implemented <span class="tab-count">{notImplTotal}</span>
          </button>
          <button class="tab" class:active={activeTab === 'implemented'} onclick={() => (activeTab = 'implemented')}>
            Implemented <span class="tab-count">{implTotal}</span>
          </button>
        </div>
        <button class="close" onclick={() => (open = false)} aria-label="close">×</button>
      </div>

      <div class="toolbar">
        <span class="sub">of 64 designed endpoints, by owner</span>
        <div class="toolbar-actions">
          <button class="link-btn" onclick={expandAll}>Expand All</button>
          <button class="link-btn" onclick={collapseAll}>Collapse All</button>
        </div>
      </div>

      <div class="panel-body">
        {#each visibleGroups as g (g.service)}
          <div class="group">
            <button class="group-head" onclick={() => (expanded[g.service] = !expanded[g.service])} aria-expanded={!!expanded[g.service]}>
              <span class="chev" class:open={expanded[g.service]}>▸</span>
              <span class="svc">{g.service}</span>
              <span class="owner">{firstName(g.owner)}</span>
              <span class="group-count">{g.items.length}</span>
            </button>
            {#if expanded[g.service]}
              <ul transition:slide={{ duration: 150 }}>
                {#each g.items as it (it.method + it.path)}
                  <li>
                    <span class="method m-{it.method.toLowerCase()}">{it.method}</span>
                    <span class="path">{it.path}</span>
                    {#if it.note}<span class="note">{it.note}</span>{/if}
                  </li>
                {/each}
              </ul>
            {/if}
          </div>
        {/each}
      </div>
    </aside>
  {/if}
{/if}

<style>
  .notch {
    position: fixed; top: 76px; right: 20px; z-index: 45;
    display: flex; align-items: center; gap: 0.55rem;
    padding: 0.5rem 1.1rem 0.5rem 1rem;
    background: #fff; border: 2px solid #6366f1; border-radius: 999px;
    box-shadow: 0 4px 14px rgba(99, 102, 241, 0.28), 0 2px 6px rgba(15, 23, 42, 0.08);
    cursor: pointer; overflow: visible;
  }
  .notch:hover { background: #f5f5ff; }
  .notch.open { background: #eef2ff; }
  .chevron { font-size: 1.15rem; line-height: 1; color: #6366f1; font-weight: 700; }
  .divider { width: 1px; align-self: stretch; background: #c7d2fe; }
  .count {
    background: #e0e7ff; color: #4338ca; border-radius: 999px; font-weight: 800;
    padding: 0.2rem 0.75rem; font-size: 0.85rem; line-height: 1.2;
  }
  .nub {
    position: absolute; right: -14px; top: 50%; transform: translateY(-50%);
    width: 7px; height: 55%; background: #6366f1; border-radius: 4px;
  }

  .scrim { position: fixed; inset: 0; background: rgba(15, 23, 42, 0.25); z-index: 46; }

  .panel {
    position: fixed; top: 0; right: 0; height: 100vh; width: min(420px, 92vw); z-index: 47;
    background: #fff; box-shadow: -8px 0 32px rgba(15, 30, 61, 0.18);
    display: flex; flex-direction: column; overflow: hidden;
  }
  .panel-head {
    display: flex; align-items: flex-start; justify-content: space-between; gap: 0.5rem;
    padding: 0.6rem 0.6rem 0 1.1rem; border-bottom: 1px solid #fcd34d; background: #fffbeb; color: #78350f;
  }
  .tabs { display: flex; gap: 0.25rem; }
  .tab {
    background: none; border: none; padding: 0.55rem 0.2rem 0.6rem; margin-right: 0.9rem;
    font-weight: 700; font-size: 0.86rem; color: #92400e; border-bottom: 2px solid transparent; cursor: pointer;
  }
  .tab.active { color: #78350f; border-bottom-color: #d97706; }
  .tab-count {
    background: rgba(146, 64, 14, 0.12); border-radius: 999px; padding: 0.02rem 0.4rem;
    font-size: 0.68rem; margin-left: 0.25rem;
  }
  .tab.active .tab-count { background: #d97706; color: #fff; }
  .close { background: none; border: none; font-size: 1.1rem; color: #78350f; cursor: pointer; line-height: 1; margin-top: 0.3rem; }

  .toolbar {
    display: flex; align-items: center; justify-content: space-between; gap: 0.5rem;
    padding: 0.5rem 1.1rem; border-bottom: 1px solid var(--border);
  }
  .sub { font-size: 0.74rem; color: var(--text-2); }
  .toolbar-actions { display: flex; gap: 0.7rem; }
  .link-btn { background: none; border: none; color: var(--primary); font-size: 0.74rem; font-weight: 600; cursor: pointer; padding: 0; }
  .link-btn:hover { text-decoration: underline; }

  .panel-body { flex: 1; overflow-y: auto; padding: 0.25rem 1.1rem 1.5rem; }
  .group { border-bottom: 1px solid var(--border); }
  .group:last-child { border-bottom: none; }
  .group-head {
    width: 100%; display: flex; align-items: center; gap: 0.5rem; padding: 0.65rem 0;
    background: none; border: none; cursor: pointer; text-align: left; font: inherit;
  }
  .chev { font-size: 0.68rem; color: var(--text-3); transition: transform 0.15s; display: inline-block; }
  .chev.open { transform: rotate(90deg); }
  .svc { font-weight: 700; font-size: 0.82rem; font-family: ui-monospace, Menlo, monospace; }
  .owner { color: var(--text-2); font-size: 0.78rem; }
  .group-count {
    margin-left: auto; background: var(--bg); color: var(--text-2); border-radius: 999px;
    padding: 0.05rem 0.45rem; font-size: 0.7rem; font-weight: 700;
  }
  ul { list-style: none; margin: 0 0 0.75rem; padding: 0 0 0 1.2rem; display: flex; flex-direction: column; gap: 0.35rem; overflow: hidden; }
  li { display: flex; align-items: baseline; gap: 0.4rem; font-size: 0.78rem; flex-wrap: wrap; }
  .method {
    font-family: ui-monospace, Menlo, monospace; font-size: 0.66rem; font-weight: 700;
    padding: 0.05rem 0.35rem; border-radius: 5px; flex-shrink: 0;
  }
  .m-get { background: #dbeafe; color: #1e40af; }
  .m-post { background: #dcfce7; color: #166534; }
  .m-put { background: #fef3c7; color: #92400e; }
  .m-delete { background: #fee2e2; color: #991b1b; }
  .path { font-family: ui-monospace, Menlo, monospace; font-size: 0.76rem; color: var(--text); word-break: break-all; }
  .note { font-size: 0.68rem; color: var(--text-3); font-style: italic; }
</style>
