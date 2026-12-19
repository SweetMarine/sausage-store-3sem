package terratest

import (
	"context"
	"fmt"
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
	"github.com/yandex-cloud/go-genproto/yandex/cloud/compute/v1"
	"github.com/yandex-cloud/go-genproto/yandex/cloud/vpc/v1"
	ycsdk "github.com/yandex-cloud/go-sdk"
)

// Проверяет, что у ВМ prod есть группа безопасности, и что её имя в облаке
// совпадает с именем, указанным в terraform-файлах (terraform.tfvars).
func TestProdVMSecurityGroup(t *testing.T) {
	terraformOptions := &terraform.Options{
		TerraformDir: "..",
		NoColor:      true,
	}

	// Инфраструктура уже создана job'ом apply — читаем outputs из state
	terraform.Init(t, terraformOptions)

	// Имя группы безопасности, как оно задано в terraform-файлах
	expectedSGName := terraform.GetVariableAsStringFromVarFile(t, "../terraform.tfvars", "security_group_name")

	folderID := terraform.Output(t, terraformOptions, "folder_id")
	vmProdName := terraform.Output(t, terraformOptions, "vm_prod_name")
	sgID := terraform.Output(t, terraformOptions, "security_group_id")
	sgNameFromState := terraform.Output(t, terraformOptions, "security_group_name")

	require.NotEmpty(t, sgID, "Security group ID output should not be empty")
	assert.Equal(t, expectedSGName, sgNameFromState, "Security group name in state does not match terraform.tfvars")

	ctx := context.Background()
	yc, err := ycsdk.Build(ctx, ycsdk.Config{Credentials: getYCToken(t)})
	require.NoError(t, err, "Failed to initialize Yandex Cloud SDK")

	// Находим ВМ prod в облаке
	instances, err := yc.Compute().Instance().List(ctx, &compute.ListInstancesRequest{
		FolderId: folderID,
		Filter:   fmt.Sprintf("name = %q", vmProdName),
	})
	require.NoError(t, err, "Failed to list instances")
	require.Len(t, instances.Instances, 1, "Prod VM %q not found in Yandex Cloud", vmProdName)
	prodVM := instances.Instances[0]

	// У сетевого интерфейса prod-ВМ должна быть назначена группа безопасности
	var attachedSGs []string
	for _, nic := range prodVM.NetworkInterfaces {
		attachedSGs = append(attachedSGs, nic.SecurityGroupIds...)
	}
	require.NotEmpty(t, attachedSGs, "Prod VM has no security groups attached")
	assert.Contains(t, attachedSGs, sgID, "Prod VM is not attached to security group %s", sgID)

	// Группа безопасности существует в облаке и её имя совпадает с terraform-файлами
	sg, err := yc.VPC().SecurityGroup().Get(ctx, &vpc.GetSecurityGroupRequest{SecurityGroupId: sgID})
	require.NoError(t, err, "Security group %s does not exist in Yandex Cloud", sgID)
	assert.Equal(t, expectedSGName, sg.Name, "Security group name in Yandex Cloud does not match terraform files")

	// Входящий трафик разрешён только на порты 22 и 8200
	var ingressPorts []int64
	for _, rule := range sg.Rules {
		if rule.Direction == vpc.SecurityGroupRule_INGRESS && rule.Ports != nil {
			ingressPorts = append(ingressPorts, rule.Ports.FromPort)
		}
	}
	assert.ElementsMatch(t, []int64{22, 8200}, ingressPorts, "Unexpected ingress ports in security group")
}
