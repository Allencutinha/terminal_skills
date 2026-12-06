# run from sandbox/av_ws; rg needs an explicit path in scripts
rg -l --type py CONFIDENCE_THRESHOLD src | xargs -I{} vim -es -c '%s/\<CONFIDENCE_THRESHOLD\>/MIN_SCORE/g' -c wq {}
git diff --stat
