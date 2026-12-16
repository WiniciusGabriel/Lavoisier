const {execFileSync} = require('node:child_process');
const {publicEncrypt,createPublicKey} = require('node:crypto');
const path = require('node:path');
const adb = path.join(process.env.LOCALAPPDATA,'Android','Sdk','platform-tools','adb.exe');
const app='com.example.lavoisier';
const serial=process.argv[2];
if(!serial) throw Error('Informe o identificador do celular.');
function executar(args,input){
  return execFileSync(adb,['-s',serial,...args],{input,stdio:['pipe','pipe','ignore'],timeout:12000});
}
function gravar(nome,conteudo){
  const copia=executar(['shell','-T','run-as',app,'tee','no_backup/'+nome],conteudo);
  if(copia.toString()!==conteudo) throw Error('Gravação incompleta.');
}
function iniciar(modo){
  executar(['shell','am','force-stop',app]);
  gravar('preparar',modo);
  executar(['shell','am','start','-n',app+'/.MainActivity']);
}
async function aguardar(nome){
  for(let i=0;i<40;i++){
    await new Promise(r=>setTimeout(r,1000));
    try{
      const dados=executar(['exec-out','run-as',app,'cat','no_backup/'+nome]);
      if(dados.length) return dados;
    }catch{}
  }
  throw Error('Tempo esgotado ao aguardar '+nome);
}
async function preparar(){
  process.loadEnvFile('backend/.env');
  const chave=process.env.PRECOMELHOR_API_KEY?.trim();
  if(!chave) throw Error('Configure backend/.env');
  delete process.env.PRECOMELHOR_API_KEY;
  executar(['shell','run-as',app,'mkdir','-p','no_backup']);
  gravar('publica.der','');
  iniciar('publica');
  const publica=createPublicKey({key:await aguardar('publica.der'),format:'der',type:'spki'});
  gravar('precos.rsa',publicEncrypt({key:publica,oaepHash:'sha1'},Buffer.from(chave)).toString('base64'));
  console.log('Credencial cifrada transferida.');
  for (const modo of ['teste','salvo']){
    gravar('teste-precos','');
    iniciar(modo);
    const resultado=(await aguardar('teste-precos')).toString();
    if(!/^(teste|salvo): \d+ produtos, \d+ falhas, salvo=(true|false)$/.test(resultado)) throw Error('Falha na verificação '+modo);
    console.log(resultado);
  }
}
preparar().catch(e=>{console.error(e.message);process.exitCode=1;});
