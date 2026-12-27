// Abre o app e cuida do uso sem internet.
(() => {
  'use strict';

  const appScript = document.currentScript.dataset.app;
  const status = document.getElementById('abrindo');

  const loadApp = () => {
    const script = document.createElement('script');
    script.src = appScript;
    script.onerror = () => {
      status.textContent =
        'Não foi possível abrir o app. Verifique a internet e recarregue a página.';
    };
    document.body.append(script);
  };

  // Uma versão nova baixada em segundo plano entra em uso na abertura
  // seguinte, antes de o app começar: nada em andamento se perde.
  const useWaitingVersion = async () => {
    const registration = await navigator.serviceWorker.getRegistration();
    const waiting = registration?.waiting;
    if (!waiting) return false;
    const replaced = new Promise((resolve) => {
      navigator.serviceWorker.addEventListener('controllerchange', () => resolve(true), { once: true });
      setTimeout(() => resolve(false), 3000);
    });
    waiting.postMessage({ type: 'activate' });
    return replaced;
  };

  // O navegador escolhe qual motor gráfico baixar. Ele e as fontes usadas são
  // guardados depois da primeira abertura.
  const keepUsedFiles = async () => {
    const registration = await navigator.serviceWorker.ready;
    const urls = performance
      .getEntriesByType('resource')
      .map((entry) => entry.name)
      .filter((url) => url.startsWith(document.baseURI));
    registration.active.postMessage({ type: 'keep', urls });
  };

  addEventListener('flutter-first-frame', () => status.remove(), { once: true });

  if (!('serviceWorker' in navigator) || !isSecureContext) {
    loadApp();
    return;
  }

  useWaitingVersion()
    .catch(() => false)
    .then((replaced) => {
      if (replaced) {
        location.reload();
        return;
      }
      loadApp();
      addEventListener('flutter-first-frame', () => {
        navigator.serviceWorker
          .register('sw.js')
          .then(keepUsedFiles)
          .catch(() => {
            // Sem service worker o app funciona, mas só com internet.
          });
      }, { once: true });
    });
})();
