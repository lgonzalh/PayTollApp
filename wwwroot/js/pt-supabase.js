// pt-supabase.js — Inicializa el cliente de Supabase (una sola vez).
(function () {
    if (!window.supabase || typeof window.supabase.createClient !== 'function') {
        console.error('No se cargó la librería supabase-js (revisa el <script> del CDN).');
        return;
    }

    var url = window.PAYTOLL_SUPABASE_URL;
    var key = window.PAYTOLL_SUPABASE_ANON_KEY;

    if (!url || !key || key.indexOf('PEGA_') === 0) {
        console.warn('Configura js/config.js con la URL y la anon key de Supabase.');
    }

    window.pt = {
        url: url,
        client: window.supabase.createClient(url, key)
    };
})();
