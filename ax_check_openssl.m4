# ===========================================================================
#     https://www.gnu.org/software/autoconf-archive/ax_check_openssl.html
# ===========================================================================
#
# SYNOPSIS
#
#   AX_CHECK_OPENSSL_2([MINIMUM-VERSION], [ACTION-IF-FOUND], [ACTION-IF-NOT-FOUND])
#   AX_CHECK_OPENSSL([ACTION-IF-FOUND], [ACTION-IF-NOT-FOUND], [MINIMUM-VERSION])
#
# DESCRIPTION
#
#   Look for OpenSSL of a particular version (or newer; any, if empty) in a
#   number of default spots (--with-openssl=yes, the default), or in a
#   user-selected spot (--with-openssl=DIR).  Sets
#
#     OPENSSL_INCLUDES to the include directives required
#     OPENSSL_LIBS to the -l directives required
#     OPENSSL_LDFLAGS to the -L or -R flags required
#
#   and calls ACTION-IF-FOUND or ACTION-IF-NOT-FOUND appropriately
#
#   --with-openssl=no disables the check: OpenSSL is not looked for, the three
#   are empty, and ACTION-IF-NOT-FOUND is called.  It can tell that from
#   OpenSSL not being found by want_openssl, which is "no" then and "yes"
#   otherwise.
#
#   MINIMUM-VERSION is MAJOR[.MINOR[.PATCH]], compared with the headers'
#   OPENSSL_VERSION_NUMBER; the letter of a release such as 1.1.1k is not
#   compared.  LibreSSL's headers always say 2.0.0.
#
#   This macro sets OPENSSL_INCLUDES such that source files should use the
#   openssl/ directory in include directives:
#
#     #include <openssl/hmac.h>
#
# BUGS
#
#   (1) Private shell variables such as save_CPPFLAGS, save_LDFLAGS, and
#   save_LIBS lack an ax_ prefix. They share configure's shell namespace
#   with callers and other macros, so they may collide with variables of the
#   same name. These variables should use macro-specific ax_ names. [Rating:
#   minor]
#
#   (2) LIBS, LDFLAGS, and CPPFLAGS are restored after ACTION-IF-FOUND or
#   ACTION-IF-NOT-FOUND has run, so changes that these actions make to the
#   variables are lost. [Rating: minor]
#
# LICENSE
#
#   Copyright (c) 2009,2010 Zmanda Inc. <http://www.zmanda.com/>
#   Copyright (c) 2009,2010 Dustin J. Mitchell <dustin@zmanda.com>
#
#   Copying and distribution of this file, with or without modification, are
#   permitted in any medium without royalty provided the copyright notice
#   and this notice are preserved. This file is offered as-is, without any
#   warranty.

# this was version 12, then patched to take a minimum version, and to support
# disabling the check for openssl
#serial 13

AU_ALIAS([CHECK_SSL], [AX_CHECK_OPENSSL])
AC_DEFUN([AX_CHECK_OPENSSL], [
    # as it was called before: the actions first, and any version unless given
    AX_CHECK_OPENSSL_2([$3],[$1],[$2])
])

AC_DEFUN([AX_CHECK_OPENSSL_2], [
    # where to look unless --with-openssl names a directory
    ssl_default_searchdirs="/usr/local/ssl /usr/lib/ssl /usr/ssl /usr/pkg /usr/local /usr"
    ssldirs="$ssl_default_searchdirs";
    want_openssl="yes";

    # empty version disables version comparison
    ax_check_openssl_version="m4_normalize([$1])"

    AC_ARG_WITH([openssl],
        [AS_HELP_STRING([--with-openssl@<:@=ARG@:>@],
            [use OpenSSL from a standard location (ARG=yes),
             from the specified location (ARG=<path>),
             or disable it (ARG=no)
             @<:@ARG=yes@:>@ ])],
        [
            if test x"$withval" = "x" || test x"$withval" = "xyes"; then
                want_openssl="yes";
                ssldirs="$ssl_default_searchdirs";
            elif test x"$withval" = "xno"; then
                want_openssl="no";
                ssldirs="";
            elif test x"$withval" = "xy" || test x"$withval" = "xye" || test x"$withval" = "xn"; then
                AC_MSG_ERROR([Invalid --with-openssl value])
            else
                # a directory: ACTION-IF-NOT-FOUND is called if it is not there
                want_openssl="yes";
                ssldirs="$withval";
            fi
        ]
        )
   AS_IF([test "x$want_openssl" = "xyes"],[
    _AX_CHECK_OPENSSL_RUNDETECT([$ax_check_openssl_version],[$2],[$3])
    ],
    [
      OPENSSL_INCLUDES=""
      OPENSSL_LIBS=""
      OPENSSL_LDFLAGS=""
      $3
    ])
    AC_SUBST([OPENSSL_INCLUDES])
    AC_SUBST([OPENSSL_LIBS])
    AC_SUBST([OPENSSL_LDFLAGS])
])

# the headers in use are of version $1.$2.$3 or newer. OPENSSL_VERSION_NUMBER
# is 0xMNNFFPPS before 3.0 (FF the patch, PP its letter), 0xMNN00PP0 since
m4_define([_AX_CHECK_OPENSSL_VERSION_PROGRAM],
          [AC_LANG_PROGRAM([[
#include <openssl/opensslv.h>
#define AX_MAJOR ((OPENSSL_VERSION_NUMBER >> 28) & 0xf)
#define AX_MINOR ((OPENSSL_VERSION_NUMBER >> 20) & 0xff)
#if OPENSSL_VERSION_NUMBER >= 0x30000000L
#define AX_PATCH ((OPENSSL_VERSION_NUMBER >> 4) & 0xff)
#else
#define AX_PATCH ((OPENSSL_VERSION_NUMBER >> 12) & 0xff)
#endif
#if AX_MAJOR * 1000000 + AX_MINOR * 1000 + AX_PATCH < $1 * 1000000 + $2 * 1000 + $3
#error OpenSSL is too old
#endif
]],[[]])])


dnl Run the detection of OpenSSL: in $ssldirs, or where it usually is if empty
AC_DEFUN([_AX_CHECK_OPENSSL_RUNDETECT], [
    ax_check_openssl_usable="no"
    ax_check_openssl_version="$1"
    found=false
    if test "x$ssldirs" = "x$ssl_default_searchdirs"; then
        # if pkg-config is installed and openssl has installed a .pc file,
        # then use that information and don't search ssldirs
        AC_CHECK_TOOL([PKG_CONFIG], [pkg-config])
        if test x"$PKG_CONFIG" != x""; then
            OPENSSL_LDFLAGS=`$PKG_CONFIG openssl --libs-only-L 2>/dev/null`
            if test $? = 0; then
                OPENSSL_LIBS=`$PKG_CONFIG openssl --libs-only-l 2>/dev/null`
                OPENSSL_INCLUDES=`$PKG_CONFIG openssl --cflags-only-I 2>/dev/null`
                found=true
            fi
        fi
    fi

    # note that we #include <openssl/foo.h>, so the OpenSSL headers have to be in
    # an 'openssl' subdirectory

    if ! $found; then
        OPENSSL_INCLUDES=
        for ssldir in $ssldirs; do
            AC_MSG_CHECKING([for include/openssl/ssl.h in $ssldir])
            if test -f "$ssldir/include/openssl/ssl.h"; then
                OPENSSL_INCLUDES="-I$ssldir/include"
                OPENSSL_LDFLAGS="-L$ssldir/lib"
                OPENSSL_LIBS="-lssl -lcrypto"
                found=true
                AC_MSG_RESULT([yes])
                break
            else
                AC_MSG_RESULT([no])
            fi
        done

        # if the file wasn't found, well, go ahead and try the link anyway -- maybe
        # it will just work!
    fi

    # try the preprocessor and linker with our new flags,
    # being careful not to pollute the global LIBS, LDFLAGS, and CPPFLAGS

    AC_MSG_CHECKING([whether compiling and linking against OpenSSL works])
    echo "Trying link with OPENSSL_LDFLAGS=$OPENSSL_LDFLAGS;" \
        "OPENSSL_LIBS=$OPENSSL_LIBS; OPENSSL_INCLUDES=$OPENSSL_INCLUDES" >&AS_MESSAGE_LOG_FD

    save_LIBS="$LIBS"
    save_LDFLAGS="$LDFLAGS"
    save_CPPFLAGS="$CPPFLAGS"
    LDFLAGS="$LDFLAGS $OPENSSL_LDFLAGS"
    LIBS="$OPENSSL_LIBS $LIBS"
    CPPFLAGS="$OPENSSL_INCLUDES $CPPFLAGS"
    AC_LINK_IFELSE(
        [AC_LANG_PROGRAM([#include <openssl/ssl.h>], [SSL_new(NULL)])],
        [
            AC_MSG_RESULT([yes])
            ax_check_openssl_usable="yes"
        ], [
            AC_MSG_RESULT([no])
            ax_check_openssl_usable="no"
        ])

    if test "x$ax_check_openssl_usable" = "xyes" && test "x$ax_check_openssl_version" != "x"; then
        ax_check_openssl_major=`expr "$ax_check_openssl_version" : '\([[0-9]]*\)'`
        ax_check_openssl_minor=`expr "$ax_check_openssl_version" : '[[0-9]]*\.\([[0-9]]*\)'`
        ax_check_openssl_patch=`expr "$ax_check_openssl_version" : '[[0-9]]*\.[[0-9]]*\.\([[0-9]]*\)'`
        if test "x$ax_check_openssl_major" = "x"; then
            AC_MSG_ERROR([Invalid minimum OpenSSL version: $ax_check_openssl_version])
        fi
        test "x$ax_check_openssl_minor" != "x" || ax_check_openssl_minor=0
        test "x$ax_check_openssl_patch" != "x" || ax_check_openssl_patch=0

        AC_MSG_CHECKING([for OpenSSL >= $ax_check_openssl_version])
        AC_COMPILE_IFELSE(
            [_AX_CHECK_OPENSSL_VERSION_PROGRAM([$ax_check_openssl_major],[$ax_check_openssl_minor],[$ax_check_openssl_patch])],
            [AC_MSG_RESULT([yes])],
            [
                AC_MSG_RESULT([no])
                ax_check_openssl_usable="no"
            ])
    fi

    AS_IF([test "x$ax_check_openssl_usable" = "xyes"], [$2], [$3])
    CPPFLAGS="$save_CPPFLAGS"
    LDFLAGS="$save_LDFLAGS"
    LIBS="$save_LIBS"

])
