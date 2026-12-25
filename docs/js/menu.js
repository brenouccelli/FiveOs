// ===== Menu do lado =====
// Abrir e fechar é com o próprio navegador (popovertarget, no HTML). Aqui ficam só os detalhes.
const menu = document.getElementById('menu');

if (menu.showPopover) {
  const topo = document.querySelector('.topo');
  const botao = document.querySelector('.btn-menu');
  const aberto = () => menu.matches(':popover-open');

  // Encosta o menu embaixo do topo, também com a página um pouco rolada
  const encostar = () => {
    menu.style.setProperty('--menu-topo', `${Math.max(0, topo.getBoundingClientRect().bottom + 14)}px`);
  };

  menu.addEventListener('beforetoggle', (e) => {
    if (e.newState === 'open') encostar();
  });
  addEventListener('scroll', () => {
    if (aberto()) encostar();
  }, { passive: true });

  // No teclado: passou do último item, o menu fecha
  menu.addEventListener('focusout', ({ relatedTarget: foiPara }) => {
    if (foiPara && foiPara !== botao && !menu.contains(foiPara)) menu.hidePopover();
  });

  // Foi para outra página: o menu fica fechado para quando a pessoa voltar
  addEventListener('pagehide', () => {
    menu.style.transition = 'none';
    if (aberto()) menu.hidePopover();
  });
  addEventListener('pageshow', () => {
    menu.style.transition = '';
  });
}
