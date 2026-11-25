#!/usr/bin/env node
'use strict';

/**
 * Validates that every distribution surface still describes MovieZen-TUI.
 *
 * Runs in CI and in the upstream-sync workflow, so an upstream merge that
 * silently restores upstream metadata fails the check instead of shipping.
 *
 * Usage: node .github/scripts/validate-package-metadata.js
 */

const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..', '..');
const failures = [];
let checked = 0;

function read(relative) {
  const full = path.join(root, relative);
  if (!fs.existsSync(full)) {
    failures.push(`${relative}: missing`);
    return '';
  }
  checked += 1;
  return fs.readFileSync(full, 'utf8');
}

function expect(label, condition) {
  checked += 1;
  if (!condition) failures.push(label);
}

const cargo = read('Cargo.toml');
const npmPkgRaw = read('npm/package.json');
const npmPkg = npmPkgRaw ? JSON.parse(npmPkgRaw) : {};
const formula = read('Formula/moviezen-tui.rb');
const scoopRaw = read('bucket/moviezen-tui.json');
const scoop = scoopRaw ? JSON.parse(scoopRaw) : {};
const baselineRaw = read('.github/upstream-sync.json');
const baseline = baselineRaw ? JSON.parse(baselineRaw) : {};
const readme = read('README.md');
const notice = read('NOTICE');

// ---------------------------------------------------------------- Cargo
const cargoVersion = (/^version = "([^"]+)"/m.exec(cargo) || [])[1] || '';
expect('Cargo.toml: package name must be moviezen-tui', /^name = "moviezen-tui"$/m.test(cargo));
expect('Cargo.toml: binary must be named moviezen', /^\[\[bin\]\]\nname = "moviezen"/m.test(cargo));
expect('Cargo.toml: library must be named moviezen_tui', /^name = "moviezen_tui"$/m.test(cargo));
expect('Cargo.toml: repository must point at MovieZen-TUI', /repository = "https:\/\/github\.com\/sufiyan-sabeel\/MovieZen-TUI"/.test(cargo));
expect('Cargo.toml: a version must be declared', /^\d+\.\d+\.\d+$/.test(cargoVersion));

// ---------------------------------------------------------------- npm
expect('npm/package.json: name must be moviezen-tui', npmPkg.name === 'moviezen-tui');
expect('npm/package.json: must expose the moviezen command', Boolean(npmPkg.bin && npmPkg.bin.moviezen));
expect('npm/package.json: must expose the moviezen-tui alias', Boolean(npmPkg.bin && npmPkg.bin['moviezen-tui']));
expect('npm/package.json: version must match Cargo.toml', npmPkg.version === cargoVersion);
expect('npm/package.json: author must be Umaiz Sufiyan', npmPkg.author === 'Umaiz Sufiyan');
expect('npm/package.json: licences must be shipped', Array.isArray(npmPkg.files) && npmPkg.files.includes('LICENSE-MIT') && npmPkg.files.includes('LICENSE-APACHE'));
for (const licence of ['npm/LICENSE-MIT', 'npm/LICENSE-APACHE']) {
    expect(`${licence}: must exist`, fs.existsSync(path.join(root, licence)));
}

// -------------------------------------------------------- package managers
expect('Formula: class must be MoviezenTui', /class MoviezenTui < Formula/.test(formula));
expect('Formula: must install the moviezen binary', /bin\.install "moviezen"/.test(formula));
expect('Formula: version must match Cargo.toml', formula.includes(`VERSION = "${cargoVersion}"`));
expect('Scoop manifest: version must match Cargo.toml', scoop.version === cargoVersion);
expect('Scoop manifest: must install the moviezen binary', JSON.stringify(scoop.bin || '').includes('moviezen'));

// ------------------------------------------------------------- baseline
expect('.github/upstream-sync.json: upstream_commit must be a sha', /^[0-9a-f]{40}$/.test(baseline.upstream_commit || ''));
expect('.github/upstream-sync.json: must name the upstream repository', baseline.upstream_repository === 'mesamirh/MovieBox-Tui');

// ------------------------------------------------------------ identity
expect('README.md: must carry the tagline', readme.includes('Your Terminal. Your Cinema. Your Zen.'));
expect('README.md: must credit the creator', readme.includes('Umaiz Sufiyan'));
expect('NOTICE: must attribute the upstream project', /MovieBox-Tui/.test(notice));

const branding = read('src/branding.rs');
expect('src/branding.rs: must define the full wordmark', branding.includes('pub const LOGO_FULL'));
expect('src/branding.rs: must define the installer wordmark', branding.includes('pub const LOGO_INSTALLER'));
expect('src/branding.rs: must credit the creator', branding.includes('pub const CREATOR: &str = "Umaiz Sufiyan"'));

// -------------------------------------------------------------- result
if (failures.length === 0) {
    process.stdout.write(`package metadata: ${checked} checks passed\n`);
    process.exit(0);
}
process.stdout.write(`package metadata: ${failures.length} of ${checked} checks failed\n`);
for (const failure of failures) process.stdout.write(`  - ${failure}\n`);
process.exit(1);
