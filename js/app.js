/* CuraNova shared client utilities */
(function (window) {
    "use strict";

    function csrfToken() {
        var meta = document.querySelector('meta[name="csrf-token"]');
        return meta ? meta.getAttribute("content") : "";
    }

    function fetchWithCsrf(url, options) {
        var opts = Object.assign({}, options || {});
        var headers = new Headers(opts.headers || {});
        headers.set("X-Requested-With", "XMLHttpRequest");
        var method = (opts.method || "GET").toUpperCase();
        if (method !== "GET" && method !== "HEAD") {
            var token = csrfToken();
            if (token) {
                headers.set("X-CSRF-Token", token);
            }
        }
        opts.headers = headers;
        return fetch(url, opts).then(function (response) {
            if (response.status === 401) {
                window.location.href = "login.jsp";
                throw new Error("Session expired");
            }
            return response;
        });
    }

    function debounce(fn, delayMs) {
        var timer = null;
        return function () {
            var ctx = this;
            var args = arguments;
            clearTimeout(timer);
            timer = setTimeout(function () {
                fn.apply(ctx, args);
            }, delayMs);
        };
    }

    function showToast(toastId, msgId, message, type) {
        var el = document.getElementById(toastId);
        var msgEl = document.getElementById(msgId);
        if (!el || !msgEl || typeof bootstrap === "undefined") {
            return;
        }
        el.classList.remove("text-bg-success", "text-bg-danger", "text-bg-warning", "text-bg-info");
        el.classList.add("text-bg-" + (type || "success"));
        msgEl.textContent = message;
        bootstrap.Toast.getOrCreateInstance(el, { delay: 3200 }).show();
    }

    window.CuraNova = {
        csrfToken: csrfToken,
        fetchWithCsrf: fetchWithCsrf,
        debounce: debounce,
        showToast: showToast
    };
})(window);
