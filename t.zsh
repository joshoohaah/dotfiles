print "local=$LOCAL_LOADED mise_cfg=${MISE_GLOBAL_CONFIG_FILE##*/} editor=$EDITOR"
[[ $PATH == *:.:* || $PATH == *:. ]] && print "BAD: . in PATH"
for f in t2s port groot gsta gwa gwd grs gash proxyon gucca _each_repo gittyup; do whence -w $f; done | grep -v ': function' && print BAD-fn
print "kind=$KIND_EXPERIMENTAL_PROVIDER"; for a in docker k kctx tf gco gl gup gchm; do alias $a; done
whence -w gh
proxyon http://p:1 | sort | tr '\n' ' '; proxyoff; proxy
cd $HOME; mkdir -p w && cd w; for r in a b; do git init -q -b main $r; git -C $r -c user.name=t -c user.email=t@t commit -q --allow-empty -m i; done
gsta; cd a; print y > f; git add f; git -c user.name=t -c user.email=t@t commit -qm f; gount; grs 1; git log --oneline | wc -l
gwa feat/x >/dev/null 2>&1; pwd | tail -c 12; print y | gwd >/dev/null 2>&1; pwd | tail -c 5; git worktree list | wc -l
eval gl | cat; eval glh; eval gbn; t2s f && cat f
sslc dev.test 2>/dev/null; openssl x509 -in dev.test.crt -noout -ext subjectAltName | tail -1
