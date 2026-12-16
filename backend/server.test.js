const { test } = require('node:test');
const assert = require('node:assert/strict');
const { once } = require('node:events');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { criarServidor } = require('./server');

test('histórico real em disco, edição e exclusão individual', async t => {
  const pasta = fs.mkdtempSync(path.join(os.tmpdir(), 'lavoisier-'));
  const arquivo = path.join(pasta, 'historico.json');
  let servidor;
  async function iniciar() {
    servidor = criarServidor(arquivo).listen(0, '127.0.0.1');
    await once(servidor, 'listening');
  }
  async function chamar(method, status, body, id = '') {
    const resposta = await fetch('http://127.0.0.1:' + servidor.address().port + '/api/historico' + id, {
      method, headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body),
    });
    assert.equal(resposta.status, status);
    return resposta.ok ? resposta.json() : resposta.text();
  }
  t.after(() => {
    servidor.close();
    if (fs.existsSync(arquivo)) fs.unlinkSync(arquivo);
    fs.rmdirSync(pasta);
  });
  await iniciar();
  const dados = { original: 'Patinho', alternativa: 'Lombo Suíno', gramasOriginais: 150,
    gramasAlternativa: 158.6, economiaEmCentavos: 278 };
  assert.deepEqual(await chamar('GET', 200), []);
  await chamar('POST', 400, { mensagem: 'antigo' });
  await chamar('POST', 400, { ...dados, gramasOriginais: -1 });
  const [primeiro] = await chamar('POST', 201, dados);
  const [, segundo] = await chamar('POST', 201, dados);
  const alvo = '/' + primeiro.id;
  await chamar('PUT', 400, { ...dados, criadaEm: 1 }, alvo);
  const [editado] = await chamar('PUT', 200, { ...dados, gramasOriginais: 200 }, alvo);
  assert.deepEqual(editado, { ...primeiro, gramasOriginais: 200 });
  servidor.close();
  await iniciar();
  assert.deepEqual(await chamar('GET', 200), [editado, segundo]);
  assert.deepEqual(await chamar('DELETE', 200, undefined, alvo), [segundo]);
  await chamar('DELETE', 404, undefined, alvo);
  await chamar('PUT', 404, dados, alvo);
  assert.deepEqual(await chamar('GET', 200), [segundo]);
});
