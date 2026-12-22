<cfsetting enablecfoutputonly="true">
<!--- @@displayname: Sign-in unavailable --->
<!--- @@description: Shown in place of a login form when the user directory settings leave no directory available for the login --->

<cfimport taglib="/farcry/core/tags/webskin/" prefix="skin" />
<cfimport taglib="/farcry/core/tags/admin" prefix="admin" />

<skin:view typename="farLogin" template="displayHeaderLogin" />

<cfoutput>
	<div class="alert alert-warning"><admin:resource key="security.message.signinunavailable">Sign-in is not available at the moment. Please contact your administrator.</admin:resource></div>
</cfoutput>

<skin:view typename="farLogin" template="displayFooterLogin" />

<cfsetting enablecfoutputonly="false">
