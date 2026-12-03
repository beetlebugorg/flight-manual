# A command of the reference, in the format of ztcl. The key reference of
# site.fm makes an entry of the search for the command, its option, and
# its subcommand.
command greet {
    synopsis {greet ?-loud? NAME}
    summary {Says hello to NAME.}
    option -loud {
        summary {Says it in capital letters.}
    }
    subcommand list {
        synopsis {greet list}
        summary {Gives the names that it greeted.}
    }
}
