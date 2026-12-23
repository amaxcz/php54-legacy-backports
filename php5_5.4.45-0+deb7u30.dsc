-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA512

Format: 3.0 (quilt)
Source: php5
Binary: php5, php5-common, libapache2-mod-php5, libapache2-mod-php5filter, php5-cgi, php5-cli, php5-fpm, libphp5-embed, php5-dev, php5-dbg, php-pear, php5-curl, php5-enchant, php5-gd, php5-gmp, php5-imap, php5-interbase, php5-intl, php5-ldap, php5-mcrypt, php5-mysql, php5-mysqlnd, php5-odbc, php5-pgsql, php5-pspell, php5-recode, php5-snmp, php5-sqlite, php5-sybase, php5-tidy, php5-xmlrpc, php5-xsl
Architecture: any all
Version: 5.4.45-0+deb7u30
Maintainer: Debian PHP Maintainers <pkg-php-maint@lists.alioth.debian.org>
Uploaders: Ondřej Surý <ondrej@debian.org>, Sean Finney <seanius@debian.org>, Thijs Kinkhorst <thijs@debian.org>, Lior Kaplan <kaplan@debian.org>, William Dauchy <wdauchy@gmail.com>
Homepage: http://www.php.net/
Standards-Version: 3.9.3
Vcs-Browser: http://git.debian.org/?p=pkg-php/php.git
Vcs-Git: git://git.debian.org/pkg-php/php.git
Build-Depends: apache2-prefork-dev, autoconf (>= 2.63), automake (>= 1.11) | automake1.11, bison, chrpath, debhelper (>= 5), firebird-dev [!hurd-any !m68k !hppa !ppc64] | firebird2.5-dev [!hurd-any !m68k !hppa !ppc64] | firebird2.1-dev [!hurd-any !m68k !hppa !ppc64], flex, freetds-dev, hardening-wrapper, libapr1-dev (>= 1.2.7-8), libbz2-dev, libc-client-dev, libcurl4-openssl-dev | libcurl-dev, libdb-dev, libenchant-dev, libevent-dev (>= 1.4.11), libexpat1-dev (>= 1.95.2-2.1), libfreetype6-dev, libgcrypt11-dev, libgd2-xpm-dev, libglib2.0-dev, libgmp3-dev, libicu-dev, libjpeg-dev | libjpeg62-dev, libkrb5-dev, libldap2-dev, libmagic-dev, libmcrypt-dev, libmhash-dev (>= 0.8.8), libmysqlclient-dev | libmysqlclient15-dev, libonig-dev, libpam0g-dev, libpcre3-dev (>= 6.6), libpng-dev | libpng12-dev, libpq-dev, libpspell-dev, libqdbm-dev, librecode-dev, libsasl2-dev, libsnmp-dev, libsqlite3-dev, libssl-dev, libtidy-dev, libtool (>= 2.2), libwrap0-dev, libxmltok1-dev, libxml2-dev, libxslt1-dev (>= 1.0.18), locales-all | language-pack-de, mysql-server, netbase, netcat-traditional, quilt, re2c, unixodbc-dev, zlib1g-dev, tzdata
Build-Conflicts: bind-dev
Package-List: 
 libapache2-mod-php5 deb httpd optional
 libapache2-mod-php5filter deb httpd extra
 libphp5-embed deb php optional
 php-pear deb php optional
 php5 deb php optional
 php5-cgi deb php optional
 php5-cli deb php optional
 php5-common deb php optional
 php5-curl deb php optional
 php5-dbg deb debug extra
 php5-dev deb php optional
 php5-enchant deb php optional
 php5-fpm deb php optional
 php5-gd deb php optional
 php5-gmp deb php optional
 php5-imap deb php optional
 php5-interbase deb php optional
 php5-intl deb php optional
 php5-ldap deb php optional
 php5-mcrypt deb php optional
 php5-mysql deb php optional
 php5-mysqlnd deb php extra
 php5-odbc deb php optional
 php5-pgsql deb php optional
 php5-pspell deb php optional
 php5-recode deb php optional
 php5-snmp deb php optional
 php5-sqlite deb php optional
 php5-sybase deb php optional
 php5-tidy deb php optional
 php5-xmlrpc deb php optional
 php5-xsl deb php optional
Checksums-Sha1: 
 06ece3f8b53d6f4209d414a95f288771ff8f9247 15879453 php5_5.4.45.orig.tar.gz
 9afffa5bad05fd0e77d750f9cd7d0227b2ee933b 987991 php5_5.4.45-0+deb7u30.debian.tar.gz
Checksums-Sha256: 
 25bc4723955f4e352935258002af14a14a9810b491a19400d76fcdfa9d04b28f 15879453 php5_5.4.45.orig.tar.gz
 919feddd1dc9601cfc5c9414426abe12e925e1b7476ad3714286fcebdce4dd6b 987991 php5_5.4.45-0+deb7u30.debian.tar.gz
Files: 
 ba580e774ed1ab256f22d1fa69a59311 15879453 php5_5.4.45.orig.tar.gz
 647f4c4ca968169bd0620b1dcc612fa7 987991 php5_5.4.45-0+deb7u30.debian.tar.gz

-----BEGIN PGP SIGNATURE-----

iQKnBAEBCgCRFiEEYgH7/9u94Hgi6ruWlvysDTh7WEcFAl7Tdm9fFIAAAAAALgAo
aXNzdWVyLWZwckBub3RhdGlvbnMub3BlbnBncC5maWZ0aGhvcnNlbWFuLm5ldDYy
MDFGQkZGREJCREUwNzgyMkVBQkI5Njk2RkNBQzBEMzg3QjU4NDcTHGRlYmlhbkBh
bHRlaG9sei5kZQAKCRCW/KwNOHtYR2bVEACFLd3loo6lF3IGmURQK5o2Qp7JJl9f
jJ2g9urxCYCuRnYlEnyg9e2xD2YUTAnWR9jbsNlozZ0ATD0P0DeOC2Vtek20HqIk
eF2wZyU+rTJVUPf57fD6Ff4Goe77HwtqjROC9SRDHInvfcDkJlHkqTCZrdbg6bd4
dtzOjPN16dRWBVIDnCHlnDkY2g6v6Zd/vZqcn4P68RdVc8yW7Ux6lUVAij5RNiA4
D97HH5JT5PACJAOQauYjTjPzL+a01y5S+cVIx1Q6NzXCxInqSi1Hu4weHibHsxDh
uaC0Md9nIJ/GeMKMAgnstLnsBcPRqqB155blBV8p8YqbTIJgGMxw860Gj8CzJM38
LZMmdBy8jXItQRWw8MnTfrsgSxh1TrrD27ImcPw7boK/Y06aUTIYk6HN2ojDvBKD
FcgZ5298vIwAxUfzhZnAOuJ0InUBuW+Jt0uokR20DboRVAdvvpBZpMB0tlQyZAeX
HG7eRPws630NjirB2JIDB/bdw+joCMB70zf+TBBnx7WtKmqTb/UwZdHTzf9x1QuQ
/6oSBMOgchWkM0Yf+P70fnFyldynYaw+vSwiVWoXIB6NdqRCwtcnSI5Cbu6D10SI
yJiMmS4u085a8cjiTdSrS1UAbv58vHJ/q9k+en0a9x7kQUGcQQkgoumjZ7YuyoeK
6YWFVJET0uWILA==
=It0n
-----END PGP SIGNATURE-----
