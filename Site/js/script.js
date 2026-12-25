// ===== Página inicial: janela da instalação =====
// Mostra o primeiro login da Fivem OS sozinha, e dá para arrastar a barra, pausar e usar as setas do teclado.
const janela = document.querySelector('.janela');

if (janela) {
  // [porcentagem, texto que aparece na instalação de verdade]
  const etapas = [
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

  const titulo = document.getElementById('janela-titulo');
  const porcento = document.getElementById('janela-porcento');
  const texto = document.getElementById('janela-texto');
  const toque = document.getElementById('janela-toque');
  const controle = document.getElementById('janela-controle');
  const pausa = document.getElementById('janela-pausa');
  const semAnimacao = matchMedia('(prefers-reduced-motion: reduce)');

  let atual = 24; // a página abre em 24%, "Baixando o FiveM..."
  let tocando = !semAnimacao.matches;
  let relogio = 0;

  const etapaAnterior = () => etapas.findLast((e) => e[0] < atual) || etapas[0];
  const etapaSeguinte = () => etapas.find((e) => e[0] > atual) || etapas.at(-1);

  function mostrar(quanto, deslizar) {
    const frase = etapas.findLast((e) => e[0] <= quanto)[1];
    atual = quanto;
    janela.classList.toggle('sem-deslizar', !deslizar);
    janela.style.setProperty('--quanto', quanto / 100);
    porcento.textContent = quanto + '%';
    titulo.textContent = 'FiveM OS - ' + quanto + '%';
    texto.textContent = frase;
    texto.setAttribute('textLength', (frase.length * 6.5).toFixed(1));
    controle.value = quanto;
    controle.setAttribute('aria-valuetext', quanto + '%: ' + frase);
  }

  function avancar() {
    if (atual === 100) mostrar(0, false); // chegou no fim: começa de novo
    else mostrar(etapaSeguinte()[0], true);
    esperar(atual === 100 ? 3000 : 1500);
  }

  function esperar(tempo) {
    clearTimeout(relogio);
    if (tocando) relogio = setTimeout(avancar, tempo);
  }

  function tocarOuPausar(tocar) {
    tocando = tocar;
    pausa.textContent = tocando ? 'Pausar' : 'Continuar';
    esperar(1500);
  }

  // Arrastar com o mouse ou o dedo
  function arrastar(evento) {
    const barra = toque.getBoundingClientRect();
    const parte = (evento.clientX - barra.left) / barra.width;
    mostrar(Math.round(Math.min(1, Math.max(0, parte)) * 100), false);
  }

  toque.addEventListener('pointerdown', (evento) => {
    if (evento.button !== 0) return;
    toque.setPointerCapture(evento.pointerId);
    clearTimeout(relogio);
    arrastar(evento);
  });
  toque.addEventListener('pointermove', (evento) => {
    if (toque.hasPointerCapture(evento.pointerId)) arrastar(evento);
  });
  toque.addEventListener('lostpointercapture', () => esperar(3000));

  // Setas do teclado: uma etapa por vez
  controle.addEventListener('keydown', (evento) => {
    const ir = {
      ArrowRight: etapaSeguinte,
      ArrowUp: etapaSeguinte,
      ArrowLeft: etapaAnterior,
      ArrowDown: etapaAnterior,
    }[evento.key];
    if (!ir) return;
    evento.preventDefault();
    mostrar(ir()[0], true);
    esperar(3000);
  });
  controle.addEventListener('input', () => {
    mostrar(Number(controle.value), true);
    esperar(3000);
  });

  pausa.addEventListener('click', () => {
    tocarOuPausar(!tocando);
    if (tocando) avancar();
  });
  semAnimacao.addEventListener('change', () => tocarOuPausar(!semAnimacao.matches));

  mostrar(atual, false);
  tocarOuPausar(tocando);
}

// ===== Página de download: marcar os passos =====
// O que foi marcado fica guardado neste navegador (localStorage).
const passos = document.getElementById('passos');

if (passos) {
  const caixas = [...passos.querySelectorAll('input')];
  const conta = document.getElementById('passos-conta');
  const barra = document.getElementById('passos-barra');

  try {
    const guardados = JSON.parse(localStorage.getItem('fivemos-passos')) || [];
    for (const caixa of caixas) caixa.checked = guardados.includes(caixa.id);
  } catch {
    // navegador sem localStorage: os passos funcionam, só não ficam guardados
  }

  function contar() {
    const feitos = caixas.filter((caixa) => caixa.checked);
    const todos = feitos.length === caixas.length;
    conta.textContent = todos ? 'Pronto, bom jogo!' : feitos.length + ' de ' + caixas.length;
    barra.style.transform = 'scaleX(' + feitos.length / caixas.length + ')';
    try {
      localStorage.setItem('fivemos-passos', JSON.stringify(feitos.map((caixa) => caixa.id)));
    } catch {}
  }

  passos.addEventListener('change', contar);
  contar();
}
