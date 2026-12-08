<script>
  import Icon from '../components/Icon.svelte'

  // Phase 3 distributed tracing: every service already sends spans to Zipkin on every request
  // (see ZIPKIN_URL in docker-compose.yml), so unlike the stress test there's nothing to "run" —
  // this page just embeds the live Zipkin UI, proxied through the gateway at /zipkin/.
</script>

<div class="page">
  <h1 class="page-title">Distributed Tracing</h1>
  <p class="page-sub">Live request traces across all services (Phase 3), collected continuously by Zipkin. The view below is the real Zipkin UI.</p>

  <div class="card report-card">
    <h3><Icon name="activity" size={14} /> Zipkin</h3>
    <iframe class="report-frame" src="/zipkin/" title="Zipkin distributed tracing UI"></iframe>
  </div>
</div>

<style>
  .page-sub { color: var(--text-2); font-size: 0.86rem; margin-top: 0.3rem; margin-bottom: 1.1rem; }

  .report-card { padding: 1.1rem 1.2rem; }
  .report-card h3 { display: flex; align-items: center; gap: 0.4rem; font-size: 0.95rem; margin-bottom: 0.8rem; }
  .report-frame { width: 100%; height: 80vh; border: 1px solid var(--border); border-radius: 9px; }

  /* Zipkin's own UI needs real width too — same reasoning as the Gatling report page */
  .page { max-width: none; }
</style>
