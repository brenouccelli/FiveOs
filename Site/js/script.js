// ===== Rolagem =====
// Os cartões e os passos que estavam fora da tela entram de novo quando aparecem.
const entrada = new IntersectionObserver((itens) => {
  for (const { target: item, isIntersecting: naTela } of itens) {
    if (!naTela) {
      item.dataset.fora = '';
      continue;
    }
    entrada.unobserve(item);
    if ('fora' in item.dataset) {
      item.style.animation = 'none';
      item.getBoundingClientRect(); // faz o navegador perceber que a animação parou
      item.style.animation = '';
    }
  }
}, { rootMargin: '0px 0px 60px' });

for (const item of document.querySelectorAll('.cartao, .passos li')) entrada.observe(item);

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
  const cursor = document.getElementById('janela-cursor');
  const toque = document.getElementById('janela-toque');
  const controle = document.getElementById('janela-controle');
  const pausa = document.getElementById('janela-pausa');

  let atual = 0; // etapa da janela, de 0 a 100
  let desenhado = 0; // número que está na tela: no meio da animação ele ainda não chegou no "atual"
  let frase = '';
  let tocando = true;
  let relogio = 0;
  let quadro = 0;

  const etapaAnterior = () => etapas.findLast((e) => e[0] < atual) || etapas[0];
  const etapaSeguinte = () => etapas.find((e) => e[0] > atual) || etapas.at(-1);

  function desenhar(numero, escrito) {
    const inteiro = Math.round(numero) + '%';
    const largura = escrito.length * 6.5;
    desenhado = numero;
    janela.style.setProperty('--quanto', numero / 100);
    porcento.textContent = inteiro;
    titulo.textContent = 'FiveM OS - ' + inteiro;
    texto.textContent = escrito;
    texto.setAttribute('textLength', largura);
    cursor.setAttribute('x', 132.5 + largura);
  }

  // Vai até a etapa. Animado: a barra desliza, o número conta e o texto é digitado letra por letra
  function ir(numero, animado) {
    const de = desenhado;
    const inicio = performance.now();
    const nova = etapas.findLast((e) => e[0] <= numero)[1];
    const digitar = nova !== frase;

    atual = numero;
    frase = nova;
    controle.value = numero;
    controle.setAttribute('aria-valuetext', numero + '%: ' + frase);
    cancelAnimationFrame(quadro);

    function passo(agora) {
      const tempo = Math.max(0, agora - inicio);
      const parte = animado ? Math.min(1, tempo / 700) : 1;
      const letras = animado && digitar ? Math.floor(tempo / 12) : frase.length;
      desenhar(de + (numero - de) * (1 - (1 - parte) ** 3), frase.slice(0, letras));
      if (parte < 1 || letras < frase.length) quadro = requestAnimationFrame(passo);
    }
    passo(inicio);
  }

  function avancar() {
    if (atual === 100) {
      desenhado = 0; // chegou no fim: a barra volta direto para o começo
      ir(0, true);
    } else {
      ir(etapaSeguinte()[0], true);
    }
    esperar(atual === 100 ? 3500 : 1800);
  }

  function esperar(tempo, depois = avancar) {
    clearTimeout(relogio);
    if (tocando) relogio = setTimeout(depois, tempo);
  }

  // Arrastar com o mouse ou o dedo
  function arrastar(evento, animado) {
    const barra = toque.getBoundingClientRect();
    const parte = (evento.clientX - barra.left) / barra.width;
    ir(Math.round(Math.min(1, Math.max(0, parte)) * 100), animado);
  }

  toque.addEventListener('pointerdown', (evento) => {
    if (evento.button !== 0) return;
    toque.setPointerCapture(evento.pointerId);
    clearTimeout(relogio);
    arrastar(evento, true);
  });
  toque.addEventListener('pointermove', (evento) => {
    if (toque.hasPointerCapture(evento.pointerId)) arrastar(evento, false);
  });
  toque.addEventListener('lostpointercapture', () => esperar(3000));

  // Setas do teclado: uma etapa por vez
  controle.addEventListener('keydown', (evento) => {
    const destino = {
      ArrowRight: etapaSeguinte,
      ArrowUp: etapaSeguinte,
      ArrowLeft: etapaAnterior,
      ArrowDown: etapaAnterior,
    }[evento.key];
    if (!destino) return;
    evento.preventDefault();
    ir(destino()[0], true);
    esperar(3000);
  });
  controle.addEventListener('input', () => {
    ir(Number(controle.value), true);
    esperar(3000);
  });

  pausa.addEventListener('click', () => {
    tocando = !tocando;
    pausa.textContent = tocando ? 'Pausar' : 'Continuar';
    janela.classList.toggle('parada', !tocando);
    if (tocando) avancar();
    else clearTimeout(relogio);
  });

  // A janela abre vazia e vai até os 24%, "Baixando o FiveM..."
  desenhar(0, '');
  esperar(600, () => {
    ir(24, true);
    esperar(2200);
  });
}

// ===== Página de download: marcar os passos =====
// O que foi marcado fica guardado neste navegador (localStorage).
const passos = document.getElementById('passos');

if (passos) {
  const caixas = [...passos.querySelectorAll('input')];
  const conta = document.getElementById('passos-conta');
  const barra = document.getElementById('passos-barra');
  const baixar = document.getElementById('link-iso');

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
    passos.parentElement.classList.toggle('pronto', todos);
    try {
      localStorage.setItem('fivemos-passos', JSON.stringify(feitos.map((caixa) => caixa.id)));
    } catch {}
  }

  passos.addEventListener('change', contar);
  contar();

  // Clicou em baixar: a seta do botão cai três vezes
  baixar.addEventListener('click', () => baixar.classList.add('baixando'));
  baixar.addEventListener('animationend', (evento) => {
    if (evento.animationName === 'baixar') baixar.classList.remove('baixando');
  });
}
