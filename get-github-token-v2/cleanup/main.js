const fs = require('node:fs');

fs.appendFileSync(process.env.GITHUB_STATE, `token=${process.env.INPUT_TOKEN}\n`);
