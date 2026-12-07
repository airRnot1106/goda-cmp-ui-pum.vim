set nocompatible completeopt=menu
let &runtimepath = join([$ROOT, expand('<sfile>:p:h'), $PUM, $VIMRUNTIME], ',')

let s:lists = 0
function! s:show(seq, items) abort
  let s:lists += 1
  return goda_cmp#ui#pum#show(#{seq: a:seq, mode: 'i', col: 1,
        \ items: map(copy(a:items), {i, v -> #{word: v[0], menu: v[1], dup: 1,
        \   user_data: s:lists . ':' . i}})})
endfunction

function! s:selected() abort
  let item = pum#current_item()
  return pum#complete_info().selected < 0 ? [] : [item.word, item.menu, item.user_data]
endfunction

function! s:test_reselect() abort
  call s:show(1, [['aa', 'x'], ['ab', 'x']])
  call pum#map#select_relative(+2)
  call s:show(1, [['aa', 'x'], ['ab', 'x']])
  call assert_equal(['ab', 'x', '2:1'], s:selected())
  call assert_equal('2:1', g:selected[-1], 'the new reference is told')
  call s:show(1, [['a0', 'x'], ['ab', 'y'], ['aa', 'x'], ['ab', 'x']])
  call assert_equal(['ab', 'x', '3:3'], s:selected())
  call s:show(1, [['a0', 'x']])
  call assert_equal([], s:selected(), 'the item is gone')
  call assert_equal('a', getline('.'), 'nothing is inserted')
endfunction

function! s:test_reselect_dup() abort
  call s:show(1, [['ab', 'x'], ['ab', 'x']])
  call pum#map#select_relative(+2)
  call s:show(1, [['aa', 'x'], ['ab', 'x'], ['ab', 'x']])
  call assert_equal('2:2', s:selected()[2])
endfunction

function! s:test_not_reselected() abort
  call s:show(1, [['aa', 'x'], ['ab', 'x']])
  call s:show(1, [['aa', 'x'], ['ab', 'x']])
  call assert_equal([], s:selected(), 'nothing was selected')
  call pum#map#select_relative(+1)
  let g:wanted_seq = 2
  call s:show(2, [['aa', 'x'], ['ab', 'x']])
  call assert_equal([], s:selected(), 'the next request')
  call pum#set_option('auto_select', v:true)
  call s:show(2, [['ab', 'x']])
  call s:show(2, [['aa', 'x'], ['ab', 'x']])
  call assert_equal('aa', s:selected()[0], 'pum.vim selected the first item')
endfunction

function! s:test_reselect_reversed() abort
  call pum#set_option(#{reversed: v:true, direction: 'above'})
  call append(0, repeat([''], 9))
  call cursor(10, 2)
  call s:show(1, [['aa', 'x'], ['ab', 'x'], ['ac', 'x']])
  call assert_true(pum#_get().reversed)
  call pum#map#select_relative(-2)
  let item = s:selected()[0]
  call s:show(1, [['aa', 'x'], ['ab', 'x'], ['ac', 'x'], ['ad', 'x']])
  call assert_equal(item, s:selected()[0])
endfunction

function! s:test_hide_for_request() abort
  call s:show(1, [['aa', 'x'], ['ab', 'x']])
  call pum#map#insert_relative(+1)
  let g:wanted_seq = 2
  call assert_equal(0, goda_cmp#ui#pum#hide_for(#{seq: 1, mode: 'i'}))
  call assert_true(pum#visible())
  call assert_equal(1, goda_cmp#ui#pum#hide_for(#{seq: 2, mode: 'i'}))
  call assert_false(pum#visible())
endfunction

function! s:test_hide_without_request() abort
  call s:show(1, [['aa', 'x']])
  call goda_cmp#ui#pum#hide()
  call assert_false(pum#visible())
endfunction

function! Run() abort
  try
    call call('s:' . $TEST, [])
  catch
    call add(v:errors, v:throwpoint . ': ' . v:exception)
  endtry
  call writefile(v:errors + ['ran'], $OUT)
  qall!
endfunction
call feedkeys("ia\<Cmd>call Run()\<CR>", 't')
