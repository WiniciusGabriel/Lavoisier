const lojas = [20989, 19663, 819];

function normalizar(texto) {
  return texto.toLowerCase().normalize('NFD').replace(/\p{M}/gu, '');
}

function preparar(item, loja, termo) {
  const nome = item.product_name;
  const valor = Number(item.min_price);
  if (typeof nome !== 'string' || !normalizar(nome).split(/[^a-z0-9]+/).includes(termo) ||
      /\b(sopa|pastel|pizza|sabor|racao|muda|caldo|tempero|salgadinho|biscoito|torta|nuggets|lasanha|hamburguer|empanado|molho|linguica|recheio|suco|gelatina|bolo|sorvete|shampoo|sabonete)\b/.test(normalizar(nome)) ||
      !Number.isFinite(valor) || valor < 0.01 || valor > 100000) return null;
  // Só converter quando a embalagem informa a massa explicitamente.
  const massas = [...nome.matchAll(/(\d+(?:[.,]\d+)?)\s*(kg|g)\b/gi)];
  let kg = null;
  if (massas.length === 1 && !/\d\s*[xX]|[xX]\s*\d|\d\.\d{3}|cada|unidades/i.test(nome)) {
    const [, medida, unidade] = massas[0];
    kg = Number(medida.replace(',', '.')) / (unidade.toLowerCase() === 'kg' ? 1 : 1000);
  } else if (!massas.length && (item.unit_type === 'KG' || /\bkg$/i.test(nome))) {
    kg = 1;
  }
  const data = item.last_updated?.slice(0,10);
  return { loja, nome, centavos: Math.round(valor * 100),
    porKg: kg > 0 ? Math.round(valor * 100 / kg) : null,
    data: /^\d{4}-\d{2}-\d{2}$/.test(data) ? data : null };
}

function criarConsulta(requisitar = fetch, chave = process.env.PRECOMELHOR_API_KEY) {
  const cache = new Map();
  let saldo = 36;
  async function buscar(loja, termo, atualizar, evento) {
    const id = loja + ':' + termo;
    const anterior = cache.get(id);
    if (anterior?.ate > Date.now() && (!atualizar || anterior.pendente)) return anterior.resposta;
    if (!chave || saldo < 3) throw Error('Consulta indisponível');
    saldo -= 3;
    evento.chamadas++;
    const resposta = (async () => {
      const url = new URL('https://www.precomelhor.com.br/api/v1/retailers/' + loja + '/products');
      url.searchParams.set('q', termo === 'frango' ? 'peito de frango' : termo);
      url.searchParams.set('limit', '3');
      const r = await requisitar(url, { headers: {'X-API-Key': chave.trim()},
        redirect: 'error', signal: AbortSignal.timeout(12000) });
      if (!r.ok) throw Error('Falha na consulta');
      const json = await r.json();
      if (json.store?.id !== loja || !Array.isArray(json.items)) throw Error('Dados inválidos');
      saldo += 3 - Math.min(3, json.items.length);
      return json.items.map(item => preparar(item, loja, termo)).filter(Boolean);
    })();
    const entrada = {ate: Date.now() + 12 * 3600000, resposta, pendente:true};
    cache.set(id, entrada);
    try { return await resposta; } catch (erro) {
      if(anterior) cache.set(id,anterior);
      else cache.delete(id);
      throw erro;
    } finally { entrada.pendente=false; }
  }
  return async (req, res) => {
    const termo = req.query.q;
    if (typeof termo !== 'string' || !/^[a-z]{3,25}$/.test(termo)) return res.sendStatus(400);
    const evento = res.locals?.evento ?? {chamadas:0};
    const resultados = await Promise.allSettled(lojas.map(loja => buscar(loja, termo, req.query.atualizar==='1', evento)));
    const falhas = resultados.filter(r => r.status === 'rejected').length;
    const ofertas = resultados.flatMap(r => r.value || []);
    const origem = evento.chamadas ? 'Express → PreçoMelhor' : 'Express • cache do servidor';
    Object.assign(evento,{falhas,ofertas,origem});
    if (falhas === lojas.length) return res.sendStatus(503);
    return res.json({ falhas, ofertas, origem });
  };
}

module.exports = {criarConsulta, preparar};
