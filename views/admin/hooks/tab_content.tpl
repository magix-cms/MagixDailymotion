<div class="tab-pane fade" id="magix-dailymotion-pane" role="tabpanel" aria-labelledby="magix-dailymotion-tab" tabindex="0">
    <div class="card shadow-sm border-0 mt-3">
        <div class="card-body">

            {* VUE 1 : LA ZONE AJAX (Liste) *}
            <div id="magix-dailymotion-app" data-module="{$dm_module}" data-id="{$dm_id_module}">
                <div class="text-center py-5 text-muted">
                    <div class="spinner-border text-danger mb-3" role="status"></div>
                    <p>Chargement des vidéos...</p>
                </div>
            </div>

            {* VUE 2 : LE FORMULAIRE D'UPLOAD (piloté par MagixForms.initUploadForms) *}
            <div id="dm_view_form" style="display: none;">
                <div class="d-flex justify-content-between align-items-center mb-4 pb-3 border-bottom">
                    <h5 class="mb-0 text-danger" id="dm_form_title">
                        <i class="bi bi-cloud-arrow-up me-2"></i>Uploader une vidéo
                    </h5>
                    <div>
                        <button type="button" class="btn btn-outline-secondary btn-sm" onclick="dmApp.showList()">
                            <i class="bi bi-arrow-left"></i> Retour à la liste
                        </button>
                    </div>
                </div>

                <form id="dm_form_element"
                      class="upload_form"
                      action="index.php?controller=MagixDailymotion&action=upload"
                      method="post"
                      enctype="multipart/form-data"
                      data-max-size="800"
                      data-upload-label="Envoi vers le serveur en cours..."
                      data-processing-label="Transfert vers l'API Dailymotion en cours (veuillez patienter)...">

                    <input type="hidden" id="dm_id_dm_item" name="id_dm_item" value="0">
                    <input type="hidden" name="module_dm" value="{$dm_module}">
                    <input type="hidden" name="id_module" value="{$dm_id_module}">

                    {* Titre Optionnel *}
                    <div class="mb-4">
                        <label for="dm_video_title" class="form-label fw-bold">
                            <i class="bi bi-type-h1 me-2"></i>Titre de la vidéo sur Dailymotion
                        </label>
                        <input type="text" class="form-control" name="video_title" id="dm_video_title" placeholder="Ex: Présentation de notre nouveau service">
                        <div class="form-text text-muted">
                            Laissez vide pour utiliser automatiquement le nom du fichier envoyé.
                        </div>
                    </div>

                    {* Fichier Vidéo *}
                    <div class="bg-light p-4 rounded border mb-4">
                        <label class="form-label fw-bold"><i class="bi bi-file-earmark-play me-2"></i>Fichier source</label>
                        <input class="form-control form-control-lg" type="file" name="file" id="dm_file_input" accept="video/mp4,video/x-m4v,video/avi,video/quicktime,video/mpeg">
                        <div class="form-text text-muted mt-2">
                            Formats : MP4, AVI, MOV, MPEG (max. 800 Mo). La vidéo sera directement transférée sur Dailymotion.
                        </div>
                    </div>

                    {* Visibilité *}
                    <div class="mb-4">
                        <label class="form-label fw-bold"><i class="bi bi-shield-lock me-2"></i>Niveau de visibilité</label>
                        <div class="d-flex gap-4 mt-2 p-3 border rounded bg-white">
                            <div class="form-check">
                                <input class="form-check-input" type="radio" name="video_visibility" id="vis_private" value="private" checked>
                                <label class="form-check-label fw-medium text-success" for="vis_private">Privée (Tunnel de vente)</label>
                            </div>
                            <div class="form-check">
                                <input class="form-check-input" type="radio" name="video_visibility" id="vis_public" value="public">
                                <label class="form-check-label text-dark" for="vis_public">Publique</label>
                            </div>
                            <div class="form-check">
                                <input class="form-check-input" type="radio" name="video_visibility" id="vis_draft" value="draft">
                                <label class="form-check-label text-muted" for="vis_draft">Brouillon</label>
                            </div>
                        </div>
                    </div>

                    {* Barre de progression gérée automatiquement par MagixForms *}
                    <div class="progress-container d-none mb-4">
                        <div class="d-flex justify-content-between align-items-center mb-1 small fw-bold">
                            <span class="progress-status text-primary"></span>
                            <span class="progress-percentage">0%</span>
                        </div>
                        <div class="progress" style="height: 12px;">
                            <div class="progress-bar progress-bar-striped progress-bar-animated bg-primary" role="progressbar" style="width: 0%;"></div>
                        </div>
                    </div>

                    <hr class="my-4">
                    <div class="d-flex justify-content-end align-items-center">
                        <button type="button" class="btn btn-secondary me-2 px-4" id="dm_btn_cancel" onclick="dmApp.showList()">Annuler</button>
                        <button type="submit" class="btn btn-danger px-5" id="dm_btn_save">
                            <i class="bi bi-cloud-upload me-2"></i> Transférer
                        </button>
                    </div>
                </form>
            </div>

        </div>
    </div>
</div>
{* MODALE D'APERÇU / TEST DE LECTURE VIDÉO *}
<div class="modal fade" id="dm_preview_modal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content border-0 shadow">
            <div class="modal-header bg-light">
                <h5 class="modal-title fw-bold" id="dm_preview_title">Aperçu vidéo</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Fermer"></button>
            </div>
            <div class="modal-body p-0 bg-dark">
                <div class="ratio ratio-16x9">
                    <iframe id="dm_preview_iframe"
                            src=""
                            allow="autoplay; fullscreen; picture-in-picture; web-share"
                            referrerpolicy="strict-origin-when-cross-origin"
                            allowfullscreen
                            class="border-0"></iframe>
                </div>
            </div>
            <div class="modal-footer bg-light justify-content-between small">
                <span class="text-muted text-truncate" id="dm_preview_url"></span>
                <button type="button" class="btn btn-secondary btn-sm" data-bs-dismiss="modal">Fermer</button>
            </div>
        </div>
    </div>
</div>

{block name="javascripts" append}
    <script>
        {literal}
        document.addEventListener('DOMContentLoaded', function() {
            if (typeof MagixAjaxManager !== 'undefined') {
                window.dmApp = new MagixAjaxManager(
                    'magix-dailymotion-app',
                    'magix-dailymotion-tab',
                    'MagixDailymotion',
                    'dm',
                    'dm_item'
                );

                const originalAddItem = window.dmApp.addItem.bind(window.dmApp);
                window.dmApp.addItem = function() {
                    originalAddItem();
                    const fileInput = document.getElementById('dm_file_input');
                    const btnSave = document.getElementById('dm_btn_save');
                    if (fileInput) fileInput.value = '';
                    if (btnSave) {
                        btnSave.disabled = true;
                        btnSave.classList.add('disabled');
                    }
                };

                window.dmApp.previewVideo = function(embedId, title, visibility) {
                    const modalEl = document.getElementById('dm_preview_modal');
                    const iframe = document.getElementById('dm_preview_iframe');
                    const titleEl = document.getElementById('dm_preview_title');
                    const urlEl = document.getElementById('dm_preview_url');
                    const playerIdInput = document.getElementById('dm_player_id');
                    const playerId = playerIdInput ? playerIdInput.value.trim() : '';

                    if (!playerId) {
                        MagixToast.error("Veuillez renseigner votre Player ID dans la configuration du plugin MagixDailymotion.");
                        return;
                    }
                    if (!modalEl || !iframe || !embedId) {
                        MagixToast.error("Identifiant vidéo manquant pour l'aperçu.");
                        return;
                    }

                    if (modalEl.parentNode !== document.body) {
                        document.body.appendChild(modalEl);
                    }

                    const embedUrl = `https://geo.dailymotion.com/player/${encodeURIComponent(playerId)}.html?video=${encodeURIComponent(embedId)}`;
                    titleEl.textContent = `${title} (${visibility})`;
                    urlEl.textContent = embedUrl;
                    iframe.src = embedUrl;

                    const modal = bootstrap.Modal.getOrCreateInstance(modalEl);
                    modal.show();
                };

                window.dmApp.syncVideos = function() {
                    const btn = document.getElementById('dm_btn_sync');
                    const originalHtml = btn ? btn.innerHTML : '';
                    if (btn) {
                        btn.disabled = true;
                        btn.innerHTML = '<span class="spinner-border spinner-border-sm me-1"></span> Synchronisation...';
                    }

                    const formData = new FormData();
                    const tokenInput = document.getElementById('dm_hashtoken');
                    const csrfMeta = document.querySelector('meta[name="csrf-token"]');
                    const token = (csrfMeta && csrfMeta.getAttribute('content')) || (tokenInput ? tokenInput.value : '');

                    formData.append('hashtoken', token);
                    formData.append('module_dm', this.container.dataset.module);
                    formData.append('id_module', this.container.dataset.id);

                    fetch(`index.php?controller=${this.controllerName}&action=syncVideos`, {
                        method: 'POST',
                        headers: { 'X-Requested-With': 'XMLHttpRequest' },
                        body: formData
                    })
                        .then(res => res.json())
                        .then(data => {
                            if (data.status || data.success) {
                                MagixToast.success(data.message || 'Miniatures synchronisées.');
                                this.loadList();
                            } else {
                                MagixToast.error(data.message || 'Erreur de synchronisation.');
                            }
                        })
                        .catch(() => {
                            MagixToast.error('Erreur réseau lors de la synchronisation.');
                        })
                        .finally(() => {
                            if (btn) {
                                btn.disabled = false;
                                btn.innerHTML = originalHtml;
                            }
                        });
                };
            }

            const dmForm = document.getElementById('dm_form_element');
            if (dmForm) {
                dmForm.addEventListener('magix:uploadSuccess', function() {
                    if (window.dmApp) {
                        setTimeout(() => {
                            window.dmApp.showList();
                            window.dmApp.loadList();
                        }, 800);
                    }
                });
            }

            const previewModalEl = document.getElementById('dm_preview_modal');
            if (previewModalEl) {
                previewModalEl.addEventListener('hidden.bs.modal', function() {
                    const iframe = document.getElementById('dm_preview_iframe');
                    if (iframe) iframe.src = '';
                });
            }
        });
        {/literal}
    </script>
{/block}