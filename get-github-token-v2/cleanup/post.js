const fs = require('node:fs');
const { execFileSync } = require('node:child_process');

async function cleanup() {
  fs.rmSync(`${process.env.RUNNER_TEMP}/cdp-gitconfig`, { force: true });

  try {
    // '^$' removes only the empty value we added
    execFileSync('git', ['config', '--local', '--unset-all', 'http.https://github.com/.extraheader', '^$']);
  } catch {
    // no repo, or nothing to remove
  }

  const token = process.env.STATE_token;
  const check = await fetch('https://api.github.com/installation/repositories', {
    headers: { Authorization: `Bearer ${token}`, 'User-Agent': 'cdp-get-github-token-action' },
  });
  console.log(`Token check before revocation: HTTP ${check.status}`);
  if (!token) return;
  const res = await fetch('https://api.github.com/installation/token', {
    method: 'DELETE',
    headers: { Authorization: `Bearer ${token}`, 'User-Agent': 'cdp-get-github-token-action' },
  });
  if (!res.ok) console.log(`::warning::Token revocation returned HTTP ${res.status}`);
  const check = await fetch('https://api.github.com/installation/repositories', {
    headers: { Authorization: `Bearer ${token}`, 'User-Agent': 'cdp-get-github-token-action' },
  });
  console.log(`Token check after revocation: HTTP ${check.status}`);

}

cleanup().catch((err) => console.log(`::warning::Cleanup failed: ${err.message}`));
