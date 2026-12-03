## It's very recommended to only import the ones submodules you're to use,
##
## like `import pkg/handy_sugars/trans_imp`

import ./handy_sugars/trans_imp_all
export trans_imp_all
impExpInAbsDirDepth1 currentSourcePath()/../"handy_sugars", ["trans_imp_all"]

