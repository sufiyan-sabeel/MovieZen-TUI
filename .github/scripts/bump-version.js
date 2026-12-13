#!/usr/bin/env node
'use strict';

/**
 * MovieZen-TUI version bumping.
 *
 *   node .github/scripts/bump-version.js --next 0.1.30 minor
 *       -> prints the next version (0.2.0)
 *
 *   node .github/scripts/bump-version.js 0.2.0 [--dry-run]
 *       -> rewrites Cargo.toml, npm/package.json, the Homebrew formula and the
 *          Scoop manifest to 0.2.0 and prints what changed.
 *
 * Keeping every manifest in step is what makes the release workflow's
 * "never republish an existing version" check meaningful.
 */

const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..', '..');

function die(message) {
  process.stderr.write(`bump-version: ${message}\n`);
  process.exit(1);
}

function nextVersion(current, level) {
  const match = /^(\d+)\.(\d+)\.(\d+)$/.exec(current);
  if (!match) die(`current version "${current}" is not semver`);
  let [, major, minor, patch] = match.map(Number);
  if (level === 'major') {
    major += 1;
    minor = 0;
    patch = 0;
  } else if (level === 'minor') {
    minor += 1;
    patch = 0;
  } else if (level === 'patch') {
    patch += 1;
  } else {
    die(`unknown level "${level}" (expected major, minor or patch)`);
  }
  return `${major}.${minor}.${patch}`;
}

function currentVersion() {
  const cargo = fs.readFileSync(path.join(root, 'Cargo.toml'), 'utf8');
  const match = /^version = "([^"]+)"/m.exec(cargo);
  if (!match) die('Cargo.toml has no version');
  return match[1];
}

function main() {
  const args = process.argv.slice(2);
  const dryRun = args.includes('--dry-run');
  const positional = args.filter((arg) => !arg.startsWith('--'));

  if (positional[0] === '--next' || args[0] === '--next') {
    const [current, level] = args.slice(1);
    process.stdout.write(`${nextVersion(current, level)}\n`);
    return;
  }

  const target = positional[0];
  if (!target) die('usage: bump-version.js <version> [--dry-run] | --next <current> <level>');
  if (!/^\d+\.\d+\.\d+$/.test(target)) die(`"${target}" is not a semver version`);

  const previous = currentVersion();
  if (previous === target) {
    process.stdout.write(`version already ${target}; nothing to do\n`);
    return;
  }

  const changes = [];

  const cargoPath = path.join(root, 'Cargo.toml');
  const cargo = fs.readFileSync(cargoPath, 'utf8');
  const newCargo = cargo.replace(/^version = "[^"]+"/m, `version = "${target}"`);
  if (newCargo !== cargo) changes.push('Cargo.toml');
  if (!dryRun) fs.writeFileSync(cargoPath, newCargo);

  // Cargo.lock records the root package version; --locked fails if it drifts.
  const lockPath = path.join(root, 'Cargo.lock');
  if (fs.existsSync(lockPath)) {
    const lock = fs.readFileSync(lockPath, 'utf8');
    const newLock = lock.replace(
      /(\[\[package\]\]\nname = "moviezen-tui"\nversion = ")[^"]+(")/,
      `$1${target}$2`,
    );
    if (newLock !== lock) changes.push('Cargo.lock');
    if (!dryRun) fs.writeFileSync(lockPath, newLock);
  }

  const npmPath = path.join(root, 'npm', 'package.json');
  const pkg = JSON.parse(fs.readFileSync(npmPath, 'utf8'));
  if (pkg.version !== target) {
    pkg.version = target;
    changes.push('npm/package.json');
    if (!dryRun) fs.writeFileSync(npmPath, `${JSON.stringify(pkg, null, 2)}\n`);
  }

  const formulaPath = path.join(root, 'Formula', 'moviezen-tui.rb');
  const formula = fs.readFileSync(formulaPath, 'utf8');
  const newFormula = formula.replace(/^(\s*)VERSION = "[^"]+"/m, `$1VERSION = "${target}"`);
  if (newFormula !== formula) changes.push('Formula/moviezen-tui.rb');
  if (!dryRun) fs.writeFileSync(formulaPath, newFormula);

  const scoopPath = path.join(root, 'bucket', 'moviezen-tui.json');
  const scoop = JSON.parse(fs.readFileSync(scoopPath, 'utf8'));
  const scoopBefore = JSON.stringify(scoop);
  scoop.version = target;
  for (const arch of Object.values(scoop.architecture || {})) {
    if (typeof arch.url === 'string') {
      arch.url = arch.url.replace(/\/download\/v[^/]+\//, `/download/v${target}/`);
      arch.hash = '';
    }
  }
  if (scoop.autoupdate && scoop.autoupdate.architecture) {
    for (const arch of Object.values(scoop.autoupdate.architecture)) {
      if (typeof arch.url === 'string') {
        arch.url = arch.url.replace(/\/download\/v\$version\//, '/download/v$version/');
      }
    }
  }
  if (JSON.stringify(scoop) !== scoopBefore) {
    changes.push('bucket/moviezen-tui.json');
    if (!dryRun) fs.writeFileSync(scoopPath, `${JSON.stringify(scoop, null, 2)}\n`);
  }

  if (changes.length === 0) {
    process.stdout.write(`no manifest referenced ${previous}; nothing to do\n`);
    return;
  }
  process.stdout.write(
    `${dryRun ? 'would bump' : 'bumped'} ${previous} -> ${target} in ${changes.join(', ')}\n`,
  );
}

main();
