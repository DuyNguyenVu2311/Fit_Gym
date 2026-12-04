const assert = require('node:assert/strict');
const checks = require('../src/FitGym.Web/wwwroot/js/password-rules.js');

// Same answers as ASP.NET Core Identity's PasswordValidator (ASCII letters and digits only).
const rule = { dataset: { min: '8' } };
const met = (password, current = 'Temp@1234') => Object.keys(checks).filter(key => checks[key](password, rule, current));

assert.deepEqual(met('Abcdef1!'), ['length', 'upper', 'lower', 'digit', 'symbol', 'differs']);
assert.deepEqual(met('Abc1!'), ['upper', 'lower', 'digit', 'symbol', 'differs'], 'five characters is too short');
assert.deepEqual(met('đơư12345'), ['length', 'digit', 'symbol', 'differs'], 'Vietnamese letters count as special characters, not as lower case');
assert.deepEqual(met('ĐƠƯ12345'), ['length', 'digit', 'symbol', 'differs'], '"Đ" is not an upper-case letter for Identity');
assert.ok(!met('Temp@1234').includes('differs'), 'the temporary password cannot be reused');
assert.ok(!met('').includes('differs'), 'an empty password is not "different"');
console.log('password rules: PASS');
