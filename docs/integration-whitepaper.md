# Integrating applications using a single source of user authentication

## Motivation

The open source ecosystem offers a lot of great tools that serve different user needs. Some tools address very specific use cases,
while others satisfy a greater range of them. For many tools it makes sense to stop growing the number of use cases at some
point and focussing on the ones in its center. On the other hand users have a wide range of problems to be solved and they would
benefit from a strong and deep integration between all the tools they are using in their daily work.

This has been recognized by big tech companies, that try to sell their services as a platform. If you use GMail for your email,
it's easy to import a meeting invite into Google Calendar and from Google calendar it's very easy to create invites for Google Meet. Similarly
Jira works well together with Confluence and both tools allow users to fluently navigate between the two.

Open source applications could benefit from being part of a larger platform as well, since that would make them more accessible to their
users. This requires integrating applications with each other though, the imposed development costs are often one reason to not integrate
with more other applications or to only integrate on a very basic level, that leaves the users to wish for more.

In this document we want to outline which steps are necessary to allow an open source application to be used as part of a bigger platform,
providing a great experience to users while making sure that double work is avoided and thus development effort is used efficiently.
All of them add value for the user, one step at a time, while building on open standards as much as possible, so that the work on one
integration feature can benefit other integration features as well.

## Overview

Let's consider an example where we want to make three applications available to users as a unified platform. Our target setup could look like this:

TODO: Boxes and arrows chart: IDP box at top, below three boxes for Application A to C, each pairwise connected with arrows labeled
      "API call as user". Below them is a pool of users that access different applications (more arrows).

There is a central identity provider that's responsible for signing in users, managing their group and role memberships and knows
about their meta data such as names and email addresses.

The applications integrate to each other via API calls that are performed in the name of the user. This means when application A makes
a request to B, A does not have to filter the information returned by B for things that the user is allowed to see, because the information
returned is already limited to "the perspective" of the user for whom the request was made.

The system works securely, because the authentication information passed from application A for a request to B can't be used by B to make
additional requests to C, limiting the impact that misbehaving or compromised applications can have.

The following sections go into some detail on what's required to make this setup possible. Each section introduces a new concept that
adds value to the system and for the user, while following sections enhance what the previous sections introduced.

## Building block: Single Sign-on using OpenID Connect

The first step is to establish single sign-on: One service -- the identity provider -- is responsible to authenticate the user.
All other applications can rely on that. For the users this means they only have to enter their password once to access any of the applications associated to that identity provider. An advantage that applications can later benefit from is that every user will be uniquely identifiable,
thus it's not necessary to rely on weak links such as the email address to determine whether a user account in application A belongs to the
same real user as another user account in application B.

Single sign-on can be achieved through a standard called OpenID Connect, which itself is an extension of the OAuth 2.0 standard.
While OAuth 2.0 just defines how an application can obtain an access token from the identity provider (referred to as authorization
server in the OAuth spec), the OpenID Connect specification defines ways for the application to immediately get information about
the user that has been authenticated, such as their name and email address. This information can be gathered in one of two ways:

* By inspecting the ID token that's returned by the identity provider during authentication
* By making a web request to the UserInfo endpoint of the identity provider using an access token obtained during authentication

Using the ID token has the advantage that no further web requests are necessary, because the ID token is a JSON web token that has
been signed by the identity provider and usually contains the same information as the UserInfo endpoint would return.

TODO: Talk about back-channel logout and session handling? (also comparing the social login scenario to the platform login)

From a user's perspective there is not a lot of integration with single sign-on alone. All the applications share a common login interface,
but they can't interact with each other, so each of them is its own walled garden.

## Building block: Authenticating API calls among applications

The design of APIs can be different depending on what the API is supposed to be used for. For user-facing integrations it usually makes
sense to perform regular permissions and visibility checks in the API as well. For example if an application is managing the task list
of a user it might offer an endpoint `/api/tasks/me` that would return the tasks for the authenticated user of the API request.

If you looked at the OAuth 2.0 specifications already, you might be aware of how to obtain an access token from an identity
provider. The specification also indicates that such a token can be used to request information from a resource server, for example by passing
it as a Bearer token. However, OAuth 2.0 leaves it up to the implementors of a resource server on how to validate a token received this way.
This gap is closed by RFC 9068 which defines the so-called "JWT Profile for OAuth 2.0 Access Tokens", which specifies previous best practices
as a standard way to validate access tokens. It does so by building on top of existing standards, such as OpenID Connect that most likely led to
the emergence of those best practices in the first place.

The essential idea of RFC 9068 is that access tokens can be JSON Web Tokens (JWT) as well, that are signed by the authorization server. It defines
how certain claims of the JWT must be interpreted and validated, so that the resource server can be sure that the token is supposed to be used
for the current API request.

Let's have a look at three of those claims for now:

`sub`
: Identifies the entity on whose behalf the request is made, the so-called subject. In most cases this identifies the user of our platform. The identifier used here should be the same as the one that's indicated as a `sub` in the ID token of a user during authentication.
`aud`
: The so-called audience claim indicates for whom the token is intended. For a request to the API of application B, this should correspond to the client identifier of application B. TODO: more purpose explanation
`scope`
: TODO

TODO: Introducing RFC 9068 that covers the relevant gap in OAuth 2.0 spec (validating JWTs)

TODO: Basic "wide access" scenario that's now possible and how to implement it (important bit: requests happen from perspective of a user)

TODO: Risks of this scenario (leaked access tokens are pretty mighty)

## Building block: Using token exchange to limit audiences of a token

TODO: Explain what token exchange is and how it can improve security

TODO: Outline implementation of token exchange scenario

## Outlook and limitations

TODO: Session duration and expiring refresh tokens

TODO: Unsolved problem: Ensuring that users are provisioned across all systems. Use case: Onboarding new users; possible solutions: LDAP (pulling), SCIM (pushing)

## References

* [OpenID Connect Core 1.0](https://openid.net/specs/openid-connect-core-1_0.html)
* [RFC 6749 - OAuth 2.0](https://www.rfc-editor.org/rfc/rfc6749)
* [RFC 6750 - Bearer Tokens](https://www.rfc-editor.org/rfc/rfc6750)
* [RFC 9068 - JWT Profile for OAuth 2.0 Access Tokens](https://www.rfc-editor.org/rfc/rfc9068)
* [RFC 8693 - OAuth 2.0 Token Exchange](https://www.rfc-editor.org/rfc/rfc8693)

## Editorial TODO list:

* application or client? We should use one word consistently...
    * it's probably "application"
* Where to put this document eventually? Is it one page under `docs` or should it be placed elsewhere?
* How much name-dropping should we do? Should Keycloak be mentioned as IDP? Should examples go around the project-management sphere?
