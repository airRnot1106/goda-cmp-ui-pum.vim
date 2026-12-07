let g:done = []
let g:selected = []
let g:wanted_seq = 1

function! goda_cmp#_fresh(r) abort
  return a:r.seq == g:wanted_seq
endfunction

function! goda_cmp#_done(item, reason) abort
  call add(g:done, a:item.word)
endfunction

function! goda_cmp#_select(item) abort
  call add(g:selected, get(a:item, 'user_data', ''))
endfunction
