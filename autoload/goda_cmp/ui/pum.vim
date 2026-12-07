" The Vim side of the "pum" UI (ext/ui/pum): pum.vim. Called only by that
" UI; reaches the core through goda_cmp#_* receivers.

let s:selected_ref = ''
let s:shown_seq = -1

" The autocmds are set when the UI is first used.
function! s:setup() abort
  if exists('s:ready')
    return
  endif
  let s:ready = 1
  augroup goda_cmp_ui_pum
    autocmd!
    autocmd User PumCompleteDone call s:on_done(get(g:, 'pum#completed_item', {}))
    autocmd User PumCompleteChanged call s:on_select(exists('*pum#current_item') ? pum#current_item() : {})
  augroup END
endfunction

function! s:on_done(item) abort
  let s:selected_ref = ''
  call goda_cmp#_done(a:item, 'accept')
endfunction

function! s:on_select(item) abort
  let ref = type(a:item) == v:t_dict ? get(a:item, 'user_data', '') : ''
  let ref = type(ref) == v:t_string ? ref : ''
  " pum#update_current_item() (goda_cmp#ui#pum#update_info()) fires
  " PumCompleteChanged too: the item has not changed, and selecting it again
  " would resolve it and update its info again, without end.
  if ref !=# '' && ref ==# s:selected_ref
    return
  endif
  let s:selected_ref = ref
  call goda_cmp#_select(a:item)
endfunction

function! goda_cmp#ui#pum#show(r) abort
  call s:setup()
  if !goda_cmp#_fresh(a:r)
    return 0
  endif
  " A list shown again (goda_cmp#map#complete()) has the same references.
  let s:selected_ref = ''
  " pum.vim inserts the item in a terminal itself.
  let mode = a:r.mode ==# 't' ? 't' : mode()
  let prev = a:r.seq == s:shown_seq && goda_cmp#ui#pum#visible()
        \ && exists('*pum#complete_info') ? pum#complete_info() : {}
  let s:shown_seq = a:r.seq
  call pum#open(a:r.col, a:r.items, mode, get(a:r, 'insert', v:false))
  if get(prev, 'selected', -1) >= 0 && prev.inserted ==# ''
    call s:reselect(prev)
  endif
  if get(a:r, 'manual', v:false) && mode ==# 't' && exists('*pum#_inc_skip_complete')
    " As ddc-ui-pum: the change pum.vim makes next is its own.
    call pum#_inc_skip_complete()
  endif
  return 1
endfunction

" pum#open() forgets the selection.
function! s:reselect(prev) abort
  let info = pum#complete_info()
  if info.selected == a:prev.selected
    return
  endif
  " goda-cmp.vim gives an item another user_data in every list.
  let Identity = {_, v -> [v.word, get(v, 'abbr', ''), get(v, 'kind', ''), get(v, 'menu', '')]}
  let before = map(a:prev.items[: a:prev.selected], Identity)
  let look = before[-1]
  let looks = map(copy(info.items), Identity)
  let found = filter(range(len(looks)), {_, i -> looks[i] ==# look})
  if empty(found)
    return
  endif
  let delta = get(found, count(before, look) - 1, found[-1]) - info.selected
  call pum#map#select_relative(pum#_get().reversed ? -delta : delta)
endfunction

function! goda_cmp#ui#pum#visible() abort
  return exists('*pum#visible') && pum#visible()
endfunction

function! goda_cmp#ui#pum#hide() abort
  let s:selected_ref = ''
  if exists('*pum#visible') && pum#visible()
    call pum#close()
  endif
endfunction

" pum#close() accepts the item inserted, so the popup stays open for a request
" no longer wanted.
function! goda_cmp#ui#pum#hide_for(r) abort
  if !goda_cmp#_fresh(a:r)
    return 0
  endif
  call goda_cmp#ui#pum#hide()
  return 1
endfunction

" Did pum.vim change the text itself (inserting the selected item)?
function! goda_cmp#ui#pum#skip() abort
  return exists('*pum#skip_complete') && pum#skip_complete()
endfunction

function! goda_cmp#ui#pum#update_info(r) abort
  if a:r.ref !=# s:selected_ref || !exists('*pum#visible') || !pum#visible()
    return 0
  endif
  call pum#update_current_item({'info': a:r.info})
  return 1
endfunction
