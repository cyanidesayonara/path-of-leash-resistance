## 2026-12-13 - A flung human flies free of the post

- After a fling, your human flies free of the leash for 0.4 s while the coil
  slides off the post: no pull back along the leash, no braking of the
  flight, and the stretch the leash allows is taken out of the dog's end
  instead (yanked along behind). All three used to pull a flung human
  straight back to the post the leash was still on, so the fling died there.
- A post can be whirled from 120 px, not 70, when the leash runs straight
  from your human's hand to it: a wound leash could hold them just out of
  reach, and they stood there with no whirl for good (El Port).
- `tools/leash_audit.gd` over all 55 walks: 142 whirls, all the right way and
  flung; 141 clear of the post half a second later (132 with the leash off
  it too); none left standing pinned beside it (30 before). It now judges a
  post clear by rope points lying against it, counts only stand-stills by the
  post, and takes `--pole=X,Y` and `--sense=1` to replay one post.
- `tests/test_whirl_guided.gd`: a flung human covers their launch speed's
  distance while the leash is still round the post, and the leash holds them
  again after.
