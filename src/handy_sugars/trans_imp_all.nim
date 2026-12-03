
import std/macros
import std/os
import ./trans_imp
export `/../`

proc impExpInAbsDirDepth1Impl(dir: string, excepts: openArray[string]): NimNode =
  let ls = newNimNode nnkBracket
  for (k, name) in walkDir(dir, relative=true, checkDir=true):
    if k not_in {pcLinkToFile, pcFile}: continue
    let bname = name.changeFileExt("")
    if bname in excepts: continue
    ls.add ident bname
  let dirId = ident dir
  result = getAst(impExp(dirId, ls))
  when defined(debug):
    result.repr.echo

macro impExpInAbsDirDepth1Aux(dir: static[string], excepts: static[openArray[string]]) =
  impExpInAbsDirDepth1Impl dir, excepts

template impExpInAbsDirDepth1*(dir: static[string], excepts: static[openArray[string]] = []) =
  ## perform `impExp` on all files under `dir`, except those whose bare name is in `excepts`
  ##
  ## Common usage:
  ##
  ## ```
  ## impExpInAbsDirDepth1 currentSourcePath()/../"xxx"
  ## ```
  bind impExpInAbsDirDepth1Aux
  impExpInAbsDirDepth1Aux(dir, excepts)

