/* NEXO - comportamiento basico de interfaz */
(function () {
  'use strict';

  var body = document.body;

  // menu lateral en movil
  var toggle = document.querySelector('[data-menu-toggle]');
  var closeBtn = document.querySelector('[data-sidebar-close]');
  function setNav(open) {
    body.classList.toggle('nav-open', open);
    if (toggle) toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
  }
  if (toggle) toggle.addEventListener('click', function () { setNav(!body.classList.contains('nav-open')); });
  if (closeBtn) closeBtn.addEventListener('click', function () { setNav(false); });
  document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') setNav(false);
  });
  window.addEventListener('resize', function () {
    if (window.innerWidth > 800) setNav(false);
  });

  // mostrar / ocultar contrasena
  document.querySelectorAll('[data-password-toggle]').forEach(function (btn) {
    btn.addEventListener('click', function () {
      var id = btn.getAttribute('aria-controls');
      var input = id ? document.getElementById(id) : null;
      if (!input) return;
      var visible = input.type === 'text';
      input.type = visible ? 'password' : 'text';
      btn.setAttribute('aria-pressed', visible ? 'false' : 'true');
      btn.setAttribute('aria-label', visible ? 'mostrar contrasena' : 'ocultar contrasena');
    });
  });

  // cuentas demo: rellenar correo
  document.querySelectorAll('[data-fill-email]').forEach(function (btn) {
    btn.addEventListener('click', function () {
      var email = btn.getAttribute('data-fill-email') || '';
      var input = document.getElementById('id_correo');
      var pass = document.getElementById('id_password');
      if (input) {
        input.value = email;
        input.focus();
      }
      if (pass && !pass.value) pass.focus();
    });
  });

  // evitar doble envio
  document.querySelectorAll('form[data-loading]').forEach(function (form) {
    form.addEventListener('submit', function () {
      if (form.dataset.submitting === '1') return;
      form.dataset.submitting = '1';
      var submit = form.querySelector('[data-submit]');
      if (submit) {
        submit.classList.add('is-loading');
        submit.disabled = true;
        var label = submit.querySelector('.btn__label');
        if (label) label.textContent = 'guardando...';
      }
    });
  });

  // tablero: busqueda + filtros
  var table = document.getElementById('ordenes-table');
  if (table) {
    var search = document.getElementById('orden-search');
    var chips = Array.prototype.slice.call(document.querySelectorAll('[data-filter-status]'));
    var rows = Array.prototype.slice.call(table.querySelectorAll('tbody tr'));
    var counter = document.getElementById('ordenes-count');
    var empty = document.getElementById('ordenes-empty');
    var active = 'todas';

    function applyFilters() {
      var q = ((search && search.value) || '').trim().toLowerCase();
      var visible = 0;
      rows.forEach(function (row) {
        var status = (row.getAttribute('data-status') || '').toLowerCase();
        var hay = (row.getAttribute('data-search') || row.textContent || '').toLowerCase();
        var okStatus = active === 'todas' || status === active;
        var okQuery = !q || hay.indexOf(q) !== -1;
        var show = okStatus && okQuery;
        row.hidden = !show;
        if (show) visible++;
      });
      if (counter) counter.textContent = 'mostrando ' + visible + (visible === 1 ? ' orden' : ' ordenes');
      if (empty) {
        var hasData = rows.length > 0;
        empty.hidden = !(hasData && visible === 0);
        var h3 = empty.querySelector('h3');
        var p = empty.querySelector('p');
        if (h3 && p) {
          if (!hasData) {
            h3.textContent = 'no hay ordenes registradas';
            p.textContent = 'crea una orden para comenzar a registrar el trabajo de mantenimiento.';
          } else {
            h3.textContent = 'sin resultados';
            p.textContent = 'no hay ordenes que coincidan con la busqueda o el filtro seleccionado.';
          }
        }
      }
    }

    if (search) search.addEventListener('input', applyFilters);
    chips.forEach(function (chip) {
      chip.addEventListener('click', function () {
        active = (chip.getAttribute('data-filter-status') || 'todas').toLowerCase();
        chips.forEach(function (c) {
          var on = c === chip;
          c.classList.toggle('is-active', on);
          c.setAttribute('aria-pressed', on ? 'true' : 'false');
        });
        applyFilters();
      });
    });
  }

  // cerrar toasts
  document.querySelectorAll('[data-toast-close]').forEach(function (btn) {
    btn.addEventListener('click', function () {
      var t = btn.closest('[data-toast]');
      if (t) t.remove();
    });
  });
})();
