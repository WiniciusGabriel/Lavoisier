const test = require('node:test');
const assert = require('node:assert/strict');
const {preparar, criarConsulta} = require('./ofertas');

test('converte massa explícita, rejeita falsos positivos e evita inferir peso', () => {
  const produto = product_name => preparar({product_name,min_price:26.90},819,'frango');
  assert.equal(produto('Peito de frango 400g').porKg,6725);
  assert.equal(produto('Frango congelado 1,5kg').porKg,1793);
  assert.equal(produto('Frango congelado').porKg,null);
  assert.equal(produto('Frango 2x500g').porKg,null);
  assert.equal(produto('Sopa de frango 50g'),null);
  assert.equal(produto('Pastel de frango'),null);
});

test('mantém resultados parciais, reutiliza respostas e não repassa a chave', async () => {
  let chamadas=0;
  const consultar = criarConsulta(async url => {
    chamadas++;
    const id=Number(url.pathname.split('/')[4]);
    if(id===819) throw Error('offline');
    return {ok:true,json:async()=>({store:{id},items:[{product_name:'Arroz 1kg',min_price:6}]})};
  },'teste');
  const executar = () => consultar({query:{q:'arroz'}},{json:json=>json});
  const resultado=await executar();
  assert.equal(resultado.falhas,1);
  assert.equal(resultado.ofertas.length,2);
  assert.ok(!JSON.stringify(resultado).includes('teste'));
  await executar();
  assert.equal(chamadas,4);
});
