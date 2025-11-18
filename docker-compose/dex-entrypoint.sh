#!/bin/sh
set -e

# Create DEX config from heredoc to avoid file mount issues
cat > /etc/dex/config.docker.yaml << 'EOFCONFIG'
issuer: https://terrakube-dex.platform.local/dex

storage:
  type: memory
web:
  http: 0.0.0.0:5556
  allowedOrigins: ['*']

staticClients:
- id: terrakube-app
  redirectURIs:
  - 'https://terrakube.platform.local'
  - 'http://localhost:3000'
  - 'http://localhost:10001/login'
  - 'http://localhost:10000/login'
  - '/device/callback'
  - 'http://localhost:10000/device/callback'
  name: 'terrakube-app'
  public: true

connectors:
- type: ldap
  # Required field for connector id.
  id: ldap
  # Required field for connector name.
  name: LDAP
  config:
    # Host and optional port of the LDAP server in the form "host:port".
    # If the port is not supplied, it will be guessed based on "insecureNoSSL",
    # and "startTLS" flags. 389 for insecure or StartTLS connections, 636
    # otherwise.
    host: terrakube-ldap-service:1389

    # Following field is required if the LDAP host is not using TLS (port 389).
    # Because this option inherently leaks passwords to anyone on the same network
    # as dex, THIS OPTION MAY BE REMOVED WITHOUT WARNING IN A FUTURE RELEASE.
    #
    insecureNoSSL: true

    # If a custom certificate isn't provide, this option can be used to turn on
    # TLS certificate checks. As noted, it is insecure and shouldn't be used outside
    # of explorative phases.
    #
    insecureSkipVerify: true

    # When connecting to the server, connect using the ldap:// protocol then issue
    # a StartTLS command. If unspecified, connections will use the ldaps:// protocol
    #
    # startTLS: true

    # Path to a trusted root certificate file. Default: use the host's root CA.
    # rootCA: /etc/dex/ldap.ca

    # A raw certificate file can also be provided inline.
    # rootCAData: ( base64 encoded PEM file )

    # The DN and password for an application service account. The connector uses
    # these credentials to search for users and groups. Not required if the LDAP
    # server provides access for anonymous auth.
    # Please note that if the bind password contains a `$`, it has to be saved in an
    # environment variable which should be given as the value to `bindPW`.
    bindDN: cn=admin,dc=example,dc=org
    bindPW: admin

    # The attribute to display in the provided password prompt. If unset, will
    # display "Username"
    usernamePrompt: LDAP username

    # User search maps a username and password entered by a user to a LDAP entry.
    userSearch:
      # BaseDN to start the search from. It will translate to the query
      # "(&(objectClass=person)(uid=<username>))".
      baseDN: dc=example,dc=org
      # Optional filter to apply when searching the directory.
      filter: "(objectClass=inetOrgPerson)"

      # username attribute used for comparing user entries. This will be translated
      # and combined with the other filter as "(<attr>=<username>)".
      username: cn
      # The following three fields are direct mappings of attributes on the user entry.
      # String representation of the user.
      idAttr: cn
      # Required. Attribute to map to Email.
      emailAttr: mail
      # Maps to display name of users. No default value.
      nameAttr: cn

    # Group search queries for groups given a user entry.
    groupSearch:
      # BaseDN to start the search from. It will translate to the query
      # "(&(objectClass=group)(member=<user uid>))".
      baseDN: dc=example,dc=org
      # Optional filter to apply when searching the directory.
      filter: "(objectClass=groupOfNames)"

      # Following two fields are used to match a user to a group. It adds an additional
      # requirement to the filter that an attribute in the group must match the user's
      # attribute value.
      userAttr: DN
      groupAttr: member

      # Represents group name.
      nameAttr: cn
EOFCONFIG

echo "DEX config created successfully"
exec /usr/local/bin/dex serve /etc/dex/config.docker.yaml
