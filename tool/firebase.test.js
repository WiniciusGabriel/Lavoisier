// Exclusivo para emuladores locais. Nenhum endereço ou token de produção.
const { test } = require('node:test');
const assert = require('node:assert/strict');

async function conta() {
  const resposta = await fetch('http://127.0.0.1:19099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({returnSecureToken: true}),
  });
  assert.equal(resposta.status, 200);
  const {localId, idToken} = await resposta.json();
  assert.ok(localId && idToken);
  return {localId, idToken};
}

async function operar(usuario, dono, metodo, esperado, dados) {
  const url = new URL('http://127.0.0.1:19000/pacientes/' + dono.localId + '/historico/teste.json');
  url.searchParams.set('ns', 'demo-lavoisier-default-rtdb');
  if (usuario) url.searchParams.set('auth', usuario.idToken);
  const resposta = await fetch(url, {
    method: metodo,
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(dados),
  });
  assert.equal(resposta.status, esperado, metodo + ' retornou ' + resposta.status);
  return resposta.json();
}

test('duas contas isoladas, data imutável e validação do registro', async () => {
  const a = await conta();
  const b = await conta();
  assert.notEqual(a.localId, b.localId);
  const troca = {original: 'Patinho (Carne Magra)', alternativa: 'Lombo Suíno',
    gramasOriginais: 150, gramasAlternativa: 158.6, economiaEmCentavos: 278,
    criadaEm: {'.sv': 'timestamp'}};
  await operar(null, a, 'GET', 401);
  await operar(null, a, 'PUT', 401, troca);
  await operar(a, a, 'PUT', 200, troca);
  const salva = await operar(a, a, 'GET', 200);
  assert.ok(Number.isInteger(salva.criadaEm));
  const edicao = {...salva, gramasOriginais: 200, gramasAlternativa: 211.4, economiaEmCentavos: 371};
  await operar(a, a, 'PUT', 401, {...edicao, criadaEm: 1});
  await operar(a, a, 'PUT', 401, {...edicao, gramasOriginais: 0});
  await operar(a, a, 'PUT', 401, {...edicao, extra: true});
  await operar(a, a, 'PUT', 200, edicao);
  await operar(b, b, 'PUT', 200, troca);
  for (const [outro, dono] of [[b, a], [a, b]]) {
    await operar(outro, dono, 'GET', 401);
    await operar(outro, dono, 'PUT', 401, edicao);
    await operar(outro, dono, 'DELETE', 401);
  }
  assert.deepEqual(await operar(a, a, 'GET', 200), edicao);
  await operar(a, a, 'DELETE', 200);
  assert.equal(await operar(a, a, 'GET', 200), null);
  assert.equal((await operar(b, b, 'GET', 200)).economiaEmCentavos, 278);
  await operar(b, b, 'DELETE', 200);
});
