'use strict';
// Minimal Prometheus metrics. No dependency.
// Only business requests (POST) are measured.
// Health checks, /version and /metrics itself are not counted.

const BUCKETS = [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5]; // seconds

function createMetrics(version) {
  const byCode = new Map(); // status code -> number of requests
  const inBucket = BUCKETS.map(() => 0); // cumulative counts, as Prometheus expects
  let total = 0;
  let seconds = 0;

  function observe(code, duration) {
    byCode.set(code, (byCode.get(code) || 0) + 1);
    total += 1;
    seconds += duration;
    BUCKETS.forEach((le, i) => {
      if (duration <= le) inBucket[i] += 1;
    });
  }

  function render() {
    const cpu = process.cpuUsage();
    const lines = [];
    lines.push('# HELP http_requests_total Business requests (POST) by status code.');
    lines.push('# TYPE http_requests_total counter');
    for (const [code, n] of byCode) lines.push('http_requests_total{code="' + code + '"} ' + n);
    lines.push('# HELP http_request_duration_seconds Duration of business requests.');
    lines.push('# TYPE http_request_duration_seconds histogram');
    BUCKETS.forEach((le, i) => lines.push('http_request_duration_seconds_bucket{le="' + le + '"} ' + inBucket[i]));
    lines.push('http_request_duration_seconds_bucket{le="+Inf"} ' + total);
    lines.push('http_request_duration_seconds_sum ' + seconds);
    lines.push('http_request_duration_seconds_count ' + total);
    lines.push('# HELP process_cpu_seconds_total CPU time used by the process.');
    lines.push('# TYPE process_cpu_seconds_total counter');
    lines.push('process_cpu_seconds_total ' + (cpu.user + cpu.system) / 1e6);
    lines.push('# HELP process_resident_memory_bytes Resident memory of the process.');
    lines.push('# TYPE process_resident_memory_bytes gauge');
    lines.push('process_resident_memory_bytes ' + process.memoryUsage().rss);
    lines.push('# HELP app_info Version of the code that runs in this pod.');
    lines.push('# TYPE app_info gauge');
    lines.push('app_info{version="' + version + '"} 1');
    return lines.join('\n') + '\n';
  }

  // Wraps the request handler: serves GET /metrics and times every POST.
  function wrap(handler) {
    return (req, res) => {
      const path = req.url.split('?')[0];
      if (req.method === 'GET' && path === '/metrics') {
        res.writeHead(200, { 'Content-Type': 'text/plain; version=0.0.4' });
        return res.end(render());
      }
      if (req.method === 'POST') {
        const start = process.hrtime.bigint();
        res.on('finish', () => observe(String(res.statusCode), Number(process.hrtime.bigint() - start) / 1e9));
      }
      return handler(req, res);
    };
  }

  return { wrap, render, observe };
}

module.exports = { createMetrics };
