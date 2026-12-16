const express = require('express');
const cors = require('cors');
const fs = require('node:fs');
const path = require('node:path');
const { randomUUID } = require('node:crypto');

const arquivoEnv = path.join(__dirname, '.env');
if (fs.existsSync(arquivoEnv)) process.loadEnvFile(arquivoEnv);

const campos = ['original', 'alternativa', 'gramasOriginais', 'gramasAlternativa', 'economiaEmCentavos'];

function porcao(n) {
  return Number.isFinite(n) && n >= 0.1 && n <= 10000 && Number.isInteger(n * 10);
}

function valido(dados) {
  if (!dados || Object.keys(dados).length !== campos.length ||
      !campos.every(campo => Object.hasOwn(dados, campo))) return false;
  const { original, alternativa, gramasOriginais, gramasAlternativa, economiaEmCentavos } = dados;
  return [original, alternativa].every(nome =>
    typeof nome === 'string' && nome.trim().length > 0 && nome.length <= 200) &&
    original.trim() !== alternativa.trim() && porcao(gramasOriginais) && porcao(gramasAlternativa) &&
    Number.isSafeInteger(economiaEmCentavos) && economiaEmCentavos > 0 && economiaEmCentavos <= 1e10;
}

// Demonstração de um único usuário, restrita ao computador local.
function criarServidor(arquivo = path.join(__dirname, 'historico.local.json')) {
  const app = express();
  const origem = /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;
  app.use((req, res, next) => {
    if (!['localhost', '127.0.0.1'].includes(req.hostname) ||
        (req.headers.origin && !origem.test(req.headers.origin))) {
      return res.sendStatus(403);
    }
    res.set('Cache-Control', 'no-store');
    next();
  });
  app.use(cors({ origin: origem }));
  app.use(express.json({ limit: '8kb' }));
  const consultas = [];
  let sequencia = 0;
  app.get('/painel', (req,res) => res.sendFile(path.join(__dirname,'painel.html')));
  app.get('/api/status', (req,res) => res.json({servico:'lavoisier-express'}));
  app.get('/api/painel', (req,res) => res.json(consultas));
  app.get('/api/ofertas', (req,res,next) => {
    const termo = req.query.q;
    if (typeof termo !== 'string' || !/^[a-z]{3,25}$/.test(termo)) return res.sendStatus(400);
    const evento = {id:++sequencia, termo, inicio:Date.now(), chamadas:0};
    consultas.unshift(evento);
    consultas.splice(10);
    res.locals.evento = evento;
    res.on('finish', () => Object.assign(evento, {
      status:res.statusCode, ms:Date.now()-evento.inicio
    }));
    next();
  }, require('./ofertas').criarConsulta());
  let itens = fs.existsSync(arquivo) ? JSON.parse(fs.readFileSync(arquivo, 'utf8')) : [];
  const rota = '/api/historico';

  function confirmar(res, novos, status = 200) {
    fs.writeFileSync(arquivo + '.tmp', JSON.stringify(novos), {mode: 0o600});
    fs.renameSync(arquivo + '.tmp', arquivo);
    itens = novos;
    res.status(status).json(itens);
  }

  app.get(rota, (req, res) => res.json(itens));
  app.post(rota, (req, res) => {
    if (!valido(req.body)) return res.sendStatus(400);
    confirmar(res, [...itens, { ...req.body, id: randomUUID(), criadaEm: Date.now() }], 201);
  });
  app.put(rota + '/:id', (req, res) => {
    if (!valido(req.body)) return res.sendStatus(400);
    const indice = itens.findIndex(item => item.id === req.params.id);
    if (indice < 0) return res.sendStatus(404);
    const novos = [...itens];
    novos[indice] = { ...itens[indice], ...req.body };
    confirmar(res, novos);
  });
  app.delete(rota + '/:id', (req, res) => {
    const novos = itens.filter(item => item.id !== req.params.id);
    if (novos.length === itens.length) return res.sendStatus(404);
    confirmar(res, novos);
  });
  app.use((erro, req, res, next) => {
    res.sendStatus(erro.status === 400 || erro.status === 413 ? erro.status : 500);
  });
  return app;
}

if (require.main === module) {
  criarServidor().listen(3000, '127.0.0.1', () => console.log('Lavoisier em http://127.0.0.1:3000'));
}
module.exports = { criarServidor };
