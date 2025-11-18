#!/bin/bash
set -e

# Wait for LDAP to be ready
echo "Waiting for LDAP server to be ready..."
timeout=30
counter=0
while ! ldapsearch -x -H ldap://localhost:1389 -D "cn=admin,dc=example,dc=org" -w admin -b "dc=example,dc=org" -s base &>/dev/null; do
    sleep 1
    counter=$((counter + 1))
    if [ $counter -ge $timeout ]; then
        echo "ERROR: LDAP server did not become ready in time"
        exit 1
    fi
done

echo "LDAP server is ready. Loading users..."

# Check if users already exist
if ldapsearch -x -H ldap://localhost:1389 -D "cn=admin,dc=example,dc=org" -w admin -b "ou=users,dc=example,dc=org" "(objectClass=person)" 2>/dev/null | grep -q "numEntries:"; then
    echo "Users already exist in LDAP. Skipping import."
    exit 0
fi

# Import the LDIF file
echo "Importing LDIF data..."
if [ -f /ldifs/config-ldap.ldif ]; then
    ldapadd -x -H ldap://localhost:1389 -D "cn=admin,dc=example,dc=org" -w admin -f /ldifs/config-ldap.ldif
    echo "LDIF import complete!"
else
    echo "WARNING: /ldifs/config-ldap.ldif not found"
    exit 1
fi
