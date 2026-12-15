<cfsetting enablecfoutputonly="true" />
<!--- @@displayname: Change Password --->
<!--- @@description: Form for users to change their own password --->

<!--- import tag libraries --->
<cfimport taglib="/farcry/core/tags/formtools" prefix="ft" />
<cfimport taglib="/farcry/core/tags/admin" prefix="admin" />
<cfimport taglib="/farcry/core/tags/webskin" prefix="skin" />

<!--- own-password change is for FarCry User Directory sessions only; the account is resolved from the session userid, which names a farUser for that directory alone --->
<cfif not application.security.isLoggedIn() or application.security.getCurrentUD() neq "CLIENTUD">
	<skin:view typename="farCOAPI" webskin="webtopBodyNotFound" />
	<cfexit method="exittemplate">
</cfif>

<ft:serverSideValidation />

<!--- an impersonated session must not change the account holder's password; the self-only check below passes under impersonation (both sides resolve to the impersonated user), so guard on it explicitly --->
<cfif structKeyExists(session, "impersonator")>
	<admin:header>
	<cfoutput><h1>#application.rb.getResource('coapi.farUser.general.changepassword@label','Change password')#</h1>
	<div class="alert alert-info"><admin:resource key="coapi.farUser.changepassword.impersonating">You cannot change this user's password while impersonating them. Use the User Administration "Change password" action instead.</admin:resource></div></cfoutput>
	<admin:footer>
	<cfexit method="exittemplate">
</cfif>

<cfset stUser = getByUserId(application.factory.oUtils.listSlice(session.security.userid,1,-2,"_")) />
<cfset stObj = stUser />

<!--- user can only update their own password --->	
<cfif NOT application.factory.oUtils.listSlice(application.security.getCurrentUserID(),1,-2,"_") eq stObj.userid>
	<cfthrow message="Invalid Password Change" detail="You cannot edit other user passwords." />
</cfif>

<!----------------------------- 
ACTION	
------------------------------>
<ft:processform action="Save">
	<ft:validateFormObjects typename="farUser" objectid="#stobj.objectid#" />

	<cfif request.stFarcryFormValidation.bSuccess>
		<ft:processformobjects typename="farUser" objectid="#stobj.objectid#" r_stProperties="stProperties">
			<cfloop list="#structKeyList(stProperties)#" index="prop">
				<cfif NOT listFindNoCase("objectid,typename,password", prop)>
					<cfset structDelete(stProperties, prop)>
				</cfif>
			</cfloop>
		</ft:processformobjects>
		<skin:bubble title="Your password has been updated" rbkey="coapi.farUser.changepassword.passwordchanged" tags="security,info" />
	</cfif>
</ft:processform>

<!----------------------------- 
VIEW	
------------------------------>
<admin:header>

<cfoutput><h1>#application.rb.getResource('coapi.farUser.general.changepassword@label','Change password')#</h1></cfoutput>

<ft:form>
	<cfset stMetadata = structnew() />
	<cfset stMetadata.password.ftRenderType = "changepassword" />
	<cfset stMetadata.password.ftLabel = "Your Profile Password" />

	<!--- Paranoid security precaution: don't give the stored password to the form renderer --->
	<cfset stObj.password = "" />
	<ft:object stObject="#stObj#" typename="farUser" lfields="password" stPropMetadata="#stMetadata#" IncludeFieldSet="false"  />

	<ft:buttonPanel>
		<ft:button value="Save" text="Change Password" color="orange" />
		<ft:button value="Cancel" validate="false" />
	</ft:buttonPanel>
</ft:form>

<admin:footer>

<cfsetting enablecfoutputonly="false" />