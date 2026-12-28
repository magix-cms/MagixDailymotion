{extends file="layout.tpl"}

{block name='head:title'}Configuration Dailymotion{/block}

{block name='article'}
    <div class="d-flex justify-content-between align-items-center mb-4">
        <h1 class="h3 mb-0 text-gray-800">
            <i class="bi bi-play-btn me-2 text-danger"></i> Plugin Dailymotion
        </h1>
    </div>

    <div class="card shadow-sm border-0">
        <div class="card-header bg-white py-3 border-bottom">
            <h6 class="m-0 fw-bold text-primary">Paramètres de l'API Dailymotion</h6>
        </div>

        <div class="card-body p-4">
            <form id="dm_config_form" action="index.php?controller=MagixDailymotion&action=saveConfig" method="post" class="validate_form">
                <input type="hidden" name="hashtoken" value="{$hashtoken|default:''}">

                <div class="alert alert-info mb-4">
                    <i class="bi bi-info-circle me-2"></i>
                    Ces identifiants sont nécessaires pour uploader vos vidéos directement sur votre compte Dailymotion.
                    Avec l'authentification par mot de passe (<code>api.dailymotion.com</code>), utilisez une <strong>Clé API Publique</strong>.
                </div>

                <div class="row mb-4">
                    <div class="col-md-6">
                        <label for="apikey_dm" class="form-label fw-medium">Clé API (API Key) <span class="text-danger">*</span></label>
                        <input type="text" class="form-control" id="apikey_dm" name="apikey_dm" value="{$dm_config.apikey_dm|default:''|escape:'html'}" required>
                    </div>
                    <div class="col-md-6 mt-3 mt-md-0">
                        <label for="apisecret_dm" class="form-label fw-medium">Secret API (API Secret) <span class="text-danger">*</span></label>
                        <input type="text" class="form-control" id="apisecret_dm" name="apisecret_dm" value="{$dm_config.apisecret_dm|default:''|escape:'html'}" required>
                    </div>
                </div>
                <div class="row mb-4">
                    <div class="col-md-6">
                        <label for="player_id_dm" class="form-label fw-medium">
                            Player ID Dailymotion <span class="text-danger">*</span>
                        </label>
                        <input type="text" class="form-control" id="player_id_dm" name="player_id_dm"
                               value="{$dm_config.player_id_dm|default:''|escape:'html'}"
                               placeholder="Ex: xfh28" required>
                        <div class="form-text text-muted">
                            Obligatoire pour l'affichage en iframe. Récupérable dans Dailymotion Studio &gt; Players.
                        </div>
                    </div>
                </div>

                <div class="row mb-4">
                    <div class="col-md-6">
                        <label for="username_dm" class="form-label fw-medium">Nom d'utilisateur (Email Dailymotion) <span class="text-danger">*</span></label>
                        <input type="text" class="form-control" id="username_dm" name="username_dm" value="{$dm_config.username_dm|default:''|escape:'html'}" required>
                    </div>
                    <div class="col-md-6 mt-3 mt-md-0">
                        <label for="password_dm" class="form-label fw-medium">Mot de passe <span class="text-danger">*</span></label>
                        <input type="password" class="form-control" id="password_dm" name="password_dm" value="{$dm_config.password_dm|default:''|escape:'html'}" required>
                    </div>
                </div>

                {* Zone de résultat du test de connexion *}
                <div id="dm_test_result" class="alert d-none mb-4" role="alert"></div>

                <hr class="my-4">
                <div class="d-flex justify-content-end gap-2">
                    <button class="btn btn-outline-primary px-4" type="button" id="dm_btn_test">
                        <i class="bi bi-plug me-1"></i> Tester la connexion
                    </button>
                    <button class="btn btn-danger px-4" type="submit">
                        <i class="bi bi-save me-1"></i> Sauvegarder la configuration
                    </button>
                </div>
            </form>
        </div>
    </div>
{/block}

{block name="javascripts" append}
    <script>
        {literal}
        document.addEventListener('DOMContentLoaded', function() {
            const btnTest = document.getElementById('dm_btn_test');
            const form = document.getElementById('dm_config_form');
            const resultBox = document.getElementById('dm_test_result');

            if (!btnTest || !form) return;

            btnTest.addEventListener('click', async function() {
                const originalHtml = btnTest.innerHTML;
                btnTest.disabled = true;
                btnTest.innerHTML = '<span class="spinner-border spinner-border-sm me-1" role="status"></span> Test en cours...';

                if (resultBox) {
                    resultBox.className = 'alert d-none mb-4';
                    resultBox.textContent = '';
                }

                const formData = new FormData(form);
                const csrfMeta = document.querySelector('meta[name="csrf-token"]');
                if (csrfMeta && csrfMeta.getAttribute('content')) {
                    formData.set('hashtoken', csrfMeta.getAttribute('content'));
                }

                try {
                    const response = await fetch('index.php?controller=MagixDailymotion&action=testConfig', {
                        method: 'POST',
                        headers: { 'X-Requested-With': 'XMLHttpRequest' },
                        body: formData
                    });

                    const data = await response.json();
                    const isSuccess = Boolean(data.status || data.success);
                    const message = data.message || (isSuccess ? 'Connexion API validée.' : 'Erreur lors du test.');

                    if (resultBox) {
                        resultBox.className = `alert ${isSuccess ? 'alert-success' : 'alert-danger'} mb-4`;
                        resultBox.innerHTML = `<i class="bi ${isSuccess ? 'bi-check-circle-fill' : 'bi-exclamation-triangle-fill'} me-2"></i>${message}`;
                    }

                    if (typeof MagixToast !== 'undefined') {
                        isSuccess ? MagixToast.success(message) : MagixToast.error(message);
                    }
                } catch (error) {
                    if (resultBox) {
                        resultBox.className = 'alert alert-danger mb-4';
                        resultBox.innerHTML = '<i class="bi bi-exclamation-triangle-fill me-2"></i>Erreur réseau ou réponse serveur invalide.';
                    }
                    if (typeof MagixToast !== 'undefined') {
                        MagixToast.error('Erreur réseau lors du test de connexion.');
                    }
                } finally {
                    btnTest.disabled = false;
                    btnTest.innerHTML = originalHtml;
                }
            });
        });
        {/literal}
    </script>
{/block}