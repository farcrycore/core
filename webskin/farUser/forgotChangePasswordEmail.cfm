<cfimport taglib="/farcry/core/tags/admin" prefix="admin" />

<!--- not available while the FarCry User Directory is not enabled for sign-in --->
<cfif structKeyExists(application.security, "isUDEnabled") and not application.security.isUDEnabled("CLIENTUD")>
	<cfset application.security.showDirectoryNotEnabled() />
	<cfexit method="exittemplate">
</cfif>

<cfset stProperties = structNew() />
<cfset stProperties.objectid = stobj.objectid />
<cfset stProperties.forgotPasswordHash = application.fc.utils.generateRandomString() />

<cfset stResult = setData(stProperties="#stProperties#") />

<cfset stProfile = createObject("component", application.stcoapi["dmProfile"].packagePath).getProfile(userName="#stobj.userID#", ud="CLIENTUD") />

<cfmail from="#application.fapi.getConfig("general","adminemail")#" to="#stProfile.emailAddress#" subject="#application.fapi.getResource('coapi.farLogin.resetpassword@subject','Password reset')#" type="html">
	<admin:resource key="coapi.farLogin.resetpassword@html" var1="#encodeForHTML(stProfile.firstname)#" var2="#encodeForHTML(stProfile.lastname)#" var3="#application.fapi.getLink(type='farUser',view='forgotPasswordReset',urlParameters='rh=#stProperties.forgotPasswordHash#',includeDomain=true)#"><cfoutput>
		<p>Hello {1} {2}</p>
		<p><a href="{3}">Click here to reset your Password</a></p>
	</cfoutput></admin:resource>
</cfmail>