<input type="hidden" id="dm_hashtoken" value="{$hashtoken}">
<input type="hidden" id="dm_module" value="{$item_type}">
<input type="hidden" id="dm_id_module" value="{$item_id}">
<input type="hidden" id="dm_player_id" value="{$player_id|default:''|escape:'html'}">


<div id="dm_view_list">
    <div class="d-flex justify-content-between align-items-center mb-4">
        <h5 class="mb-0 text-gray-800">
            <i class="bi bi-camera-video me-2 text-danger"></i>Vidéos Dailymotion
        </h5>
        <div class="d-flex gap-2">
            {if !empty($videos)}
                <button type="button" class="btn btn-outline-secondary btn-sm" id="dm_btn_sync" onclick="dmApp.syncVideos()">
                    <i class="bi bi-arrow-repeat me-1"></i> Rafraîchir les miniatures
                </button>
            {/if}
            <button type="button" class="btn btn-primary btn-sm" onclick="dmApp.addItem()">
                <i class="bi bi-upload me-1"></i> Ajouter une vidéo
            </button>
        </div>
    </div>

    {if !empty($videos)}
        <div class="table-responsive bg-white rounded border">
            <table class="table table-hover align-middle mb-0">
                <thead class="table-light">
                <tr>
                    <th style="width: 40px;"></th>
                    <th style="width: 140px;">Aperçu</th>
                    <th>Vidéo &amp; Identifiants</th>
                    <th class="text-center" style="width: 130px;">Visibilité</th>
                    <th class="text-end" style="width: 140px;">Actions</th>
                </tr>
                </thead>
                <tbody class="ajax-sortable-list">
                {foreach $videos as $video}
                    {* Sélection de l'ID exact utilisé dans l'iframe (private_id si privée) *}
                    {assign var="embedId" value=$video.video_id_pdn}
                    {if $video.visibility_pdm == 'private' && !empty($video.private_id)}
                        {assign var="embedId" value=$video.private_id}
                    {/if}

                    <tr data-id="{$video.id_dm_item}">
                        <td class="text-center text-muted cursor-move" title="Glisser pour réorganiser">
                            <i class="bi bi-grip-vertical fs-5"></i>
                        </td>
                        <td>
                            {if !empty($video.thumbnail_360_url)}
                                <button type="button"
                                        class="btn p-0 border-0 position-relative d-block"
                                        onclick="dmApp.previewVideo('{$embedId|escape:'javascript'}', '{$video.name_pdn|escape:'javascript'}', '{$video.visibility_pdm|escape:'javascript'}')"
                                        title="Tester la lecture">
                                    <img src="{$video.thumbnail_360_url|escape:'html'}"
                                         alt="{$video.name_pdn|escape:'html'}"
                                         class="img-thumbnail"
                                         style="width: 120px; height: 68px; object-fit: cover;">
                                </button>
                            {else}
                                <div class="bg-light border rounded d-flex align-items-center justify-content-center text-muted" style="width: 120px; height: 68px;">
                                    <i class="bi bi-film fs-4"></i>
                                </div>
                            {/if}
                        </td>
                        <td>
                            <div class="fw-bold text-dark">{$video.name_pdn|escape:'html'}</div>
                            <div class="small text-muted mt-1">
                                <code>ID: {$video.video_id_pdn|default:'-'}</code>
                                {if $video.visibility_pdm == 'private'}
                                    {if !empty($video.private_id)}
                                        <span class="ms-2 text-success"><code>Private ID: {$video.private_id}</code></span>
                                    {else}
                                        <span class="ms-2 text-danger"><i class="bi bi-exclamation-triangle"></i> Private ID manquant (cliquez sur Rafraîchir)</span>
                                    {/if}
                                {/if}
                            </div>
                        </td>
                        <td class="text-center">
                            {if $video.visibility_pdm == 'private'}
                                <span class="badge bg-success"><i class="bi bi-lock-fill me-1"></i>Privée</span>
                            {elseif $video.visibility_pdm == 'public'}
                                <span class="badge bg-primary"><i class="bi bi-globe me-1"></i>Publique</span>
                            {else}
                                <span class="badge bg-secondary"><i class="bi bi-file-earmark me-1"></i>Brouillon</span>
                            {/if}
                        </td>
                        <td class="text-end">
                            <button type="button"
                                    class="btn btn-sm btn-outline-primary me-1"
                                    onclick="dmApp.previewVideo('{$embedId|escape:'javascript'}', '{$video.name_pdn|escape:'javascript'}', '{$video.visibility_pdm|escape:'javascript'}')"
                                    title="Tester la vidéo">
                                <i class="bi bi-play-fill"></i>
                            </button>
                            <button type="button"
                                    class="btn btn-sm btn-outline-danger"
                                    onclick="dmApp.deleteItem({$video.id_dm_item})"
                                    title="Supprimer">
                                <i class="bi bi-trash"></i>
                            </button>
                        </td>
                    </tr>
                {/foreach}
                </tbody>
            </table>
        </div>
    {else}
        <div class="alert alert-light border text-center text-muted py-4 mb-0">
            Aucune vidéo n'a été liée à cet élément.
        </div>
    {/if}
</div>
