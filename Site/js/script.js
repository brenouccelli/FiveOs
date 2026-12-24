// Janela animada da página inicial: mostra o primeiro login da Fivem OS, de 0 a 100%.
// Cada passo tem a porcentagem e o texto que aparecem na instalação de verdade.
const passos = [
  [0, 'Esperando a area de trabalho ficar pronta...'],
  [3, 'Desligando tarefas agendadas de telemetria...'],
  [7, 'Modo escuro e notificacoes desligadas...'],
  [10, 'Plano de energia promax...'],
  [13, 'Ajustes de FPS...'],
  [14, 'Baixando o Spotify Lite (github.com/TeamAntiLag)...'],
  [24, 'Baixando o FiveM...'],
  [27, 'Menos uso de RAM...'],
  [40, 'Baixando o Google Chrome...'],
  [44, 'Instalando o Google Chrome...'],
  [50, 'Instalando a Steam...'],
  [57, 'Instalando o Discord (fica minimizado, nao precisa mexer)...'],
  [76, 'Instalando o Rockstar Games Launcher...'],
  [84, 'Programas instalados.'],
  [99, 'Finalizando...'],
  [100, 'Pronto! O PC vai reiniciar.'],
];
const passoInicial = 6; // a página abre em 24%, "Baixando o FiveM..."

const titulo = document.getElementById('janela-titulo');
const barra = document.getElementById('janela-barra');
const porcento = document.getElementById('janela-porcento');
const texto = document.getElementById('janela-texto');
const semAnimacao = matchMedia('(prefers-reduced-motion: reduce)');

let atual = passoInicial;
let relogio = 0;

function mostrarPasso(n) {
  const [quanto, frase] = passos[n];
  barra.style.transition = n === 0 ? 'none' : ''; // ao recomeçar, a barra volta para 0 sem deslizar
  barra.style.transform = 'scaleX(' + quanto / 100 + ')';
  porcento.textContent = quanto + '%';
  titulo.textContent = 'FiveM OS - ' + quanto + '%';
  texto.textContent = frase;
  texto.setAttribute('textLength', (frase.length * 6.5).toFixed(1));
}

function proximoPasso() {
  atual = (atual + 1) % passos.length;
  mostrarPasso(atual);
  relogio = setTimeout(proximoPasso, passos[atual][0] === 100 ? 3000 : 1500);
}

function ligar() {
  clearTimeout(relogio);
  if (semAnimacao.matches) {
    atual = passoInicial;
    mostrarPasso(atual);
  } else {
    relogio = setTimeout(proximoPasso, 1500);
  }
}

semAnimacao.addEventListener?.('change', ligar);
ligar();
