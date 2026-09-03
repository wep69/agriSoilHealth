# Package environment used only for the mutable user indicator registry.
.sh_env <- new.env(parent = emptyenv())
.sh_env$user_registry <- NULL
